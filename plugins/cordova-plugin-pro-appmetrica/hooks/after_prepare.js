const child_process = require("child_process");
const path = require("path");
const fs = require("fs");

const APPMETRICA_GRADLE_PLUGIN_PREFERENCE = "APPMETRICA_YANDEX_ANDROID_GRADLE_PLUGIN_VERSION";
const APPMETRICA_GRADLE_PLUGIN_VERSION_FALLBACK = "2.1.0";

function findPluginDir (ctx) {
    return [
        path.join(ctx.opts.projectRoot, "plugins", "cordova-plugin-pro-appmetrica"),
        path.resolve(__dirname, "..")
    ].find(dir => fs.existsSync(dir));
}

function getAppMetricaGradlePluginVersion (ctx, pluginDir) {
    // A project-level override in config.xml wins.
    const configXmlPath = path.join(ctx.opts.projectRoot, "config.xml");
    if (fs.existsSync(configXmlPath)) {
        const configXml = fs.readFileSync(configXmlPath, "utf8");
        const override = configXml.match(
            new RegExp('<preference\\s+name="' + APPMETRICA_GRADLE_PLUGIN_PREFERENCE + '"\\s+value="([^"]+)"')
        );
        if (override)
            return override[1];
    }

    // Otherwise use the default declared by the installed plugin.
    const pluginXmlPath = path.join(pluginDir, "plugin.xml");
    if (fs.existsSync(pluginXmlPath)) {
        const pluginXml = fs.readFileSync(pluginXmlPath, "utf8");
        const defaultMatch = pluginXml.match(
            new RegExp('<preference\\s+name="' + APPMETRICA_GRADLE_PLUGIN_PREFERENCE + '"\\s+default="([^"]+)"')
        );
        if (defaultMatch)
            return defaultMatch[1];
    }

    return APPMETRICA_GRADLE_PLUGIN_VERSION_FALLBACK;
}

function fixIosDeploymentTarget (ctx) {
    if (!ctx.opts.platforms.includes('ios'))
        return;

    const podfilePath = path.join(ctx.opts.projectRoot, "platforms/ios/Podfile");

    if (!fs.existsSync(podfilePath)) {
        console.log("Podfile not found, skipping deployment target fix");
        return;
    }

    let podfile = fs.readFileSync(podfilePath, "utf8");
    const minRequiredIos = "13.0";

    // Check if the deployment target needs updating
    const platformMatch = podfile.match(/platform\s+:ios,\s*'([\d.]+)'/);
    if (platformMatch && platformMatch[1] !== minRequiredIos) {
        podfile = podfile.replace(
            /platform\s+:ios,\s*'[\d.]+'/,
            `platform :ios, '${minRequiredIos}'`
        );
        fs.writeFileSync(podfilePath, podfile);
        console.log(`Updated Podfile iOS deployment target to ${minRequiredIos}`);
    }
}

function podInstall (ctx) {
    if (!ctx.opts.platforms.includes('ios'))
        return;

    return new Promise((resolve, reject) => {
        console.log("Running pod install");
        child_process.exec("pod install", { cwd: path.join(ctx.opts.projectRoot, "platforms/ios/") }, (err, stdout, stderr) => {
            if (err)
            {
                console.log("Pod install failed");
                if (stdout)
                    console.log(stdout);
                if (stderr)
                    console.log(stderr);
                reject();
            }
            else {
                console.log("Pod install succeeded");
                resolve();
            }
        });
    });
}

function androidXUpgrade (ctx) {
    if (!ctx.opts.platforms.includes('android'))
        return;

    const enableAndroidX = "android.useAndroidX=true";
    const enableJetifier = "android.enableJetifier=true";
    const gradlePropertiesPath = "./platforms/android/gradle.properties";

    let gradleProperties = fs.readFileSync(gradlePropertiesPath, "utf8");

    if (gradleProperties)
    {
        const isAndroidXEnabled = gradleProperties.includes(enableAndroidX);
        const isJetifierEnabled = gradleProperties.includes(enableJetifier);

        if (isAndroidXEnabled && isJetifierEnabled)
            return;

        if (isAndroidXEnabled === false)
            gradleProperties += "\n" + enableAndroidX;

        if (isJetifierEnabled === false)
            gradleProperties += "\n" + enableJetifier;

        fs.writeFileSync(gradlePropertiesPath, gradleProperties);
    }
}

function applyAppMetricaRepositories (ctx) {
    if (!ctx.opts.platforms.includes('android'))
        return;

    // cordova-android 10+ applies repositories.gradle from the project-level
    // build.gradle. If mavenCentral() is missing (older cordova-android
    // templates shipped google() + jcenter()), install the plugin's copy so the
    // AppMetrica SDK and Gradle Plugin can resolve per the official docs.
    const targetPath = path.join(ctx.opts.projectRoot, "platforms", "android", "repositories.gradle");
    if (!fs.existsSync(targetPath)) {
        // Older cordova-android versions have no repositories.gradle; nothing to do.
        return;
    }

    const target = fs.readFileSync(targetPath, "utf8");
    if (target.includes("mavenCentral()"))
        return; // already resolvable; leave any user customizations alone

    const pluginDir = findPluginDir(ctx);
    if (!pluginDir) {
        console.log("cordova-plugin-pro-appmetrica plugin directory not found, skipping");
        return;
    }

    const sourcePath = path.join(pluginDir, "src", "android", "gradle", "repositories.gradle");
    if (!fs.existsSync(sourcePath)) {
        console.log("AppMetrica repositories.gradle not found, skipping");
        return;
    }

    fs.writeFileSync(targetPath, fs.readFileSync(sourcePath, "utf8"));
    console.log("Applied AppMetrica repositories.gradle to the project-level build.gradle");
}

function applyAppMetricaGradlePlugin (ctx) {
    if (!ctx.opts.platforms.includes('android'))
        return;

    // The AppMetrica Gradle Plugin must be on the app module's buildscript
    // classpath for `apply plugin: 'io.appmetrica.analytics'` (used by
    // appmetrica-config.gradle) to resolve. Add it to app/build.gradle.
    // The buildscript repositories there already include mavenCentral().
    const appBuildGradlePath = path.join(ctx.opts.projectRoot, "platforms", "android", "app", "build.gradle");
    if (!fs.existsSync(appBuildGradlePath)) {
        console.log("app/build.gradle not found, skipping AppMetrica Gradle Plugin classpath");
        return;
    }

    const pluginDir = findPluginDir(ctx);
    if (!pluginDir) {
        console.log("cordova-plugin-pro-appmetrica plugin directory not found, skipping");
        return;
    }

    const desiredClasspath = "classpath 'io.appmetrica.analytics:gradle:" + getAppMetricaGradlePluginVersion(ctx, pluginDir) + "'";
    const existingClasspath = /classpath\s+['"]io\.appmetrica\.analytics:gradle:[^'"\n]+['"]/;
    const gradle = fs.readFileSync(appBuildGradlePath, "utf8");

    if (existingClasspath.test(gradle)) {
        // Already present; update the version if it drifted.
        if (gradle.match(existingClasspath)[0] !== desiredClasspath) {
            fs.writeFileSync(appBuildGradlePath, gradle.replace(existingClasspath, desiredClasspath));
            console.log("Updated AppMetrica Gradle Plugin classpath in app/build.gradle");
        }
        return;
    }

    // Insert right after the Android Gradle Plugin classpath line.
    const agpClasspath = /classpath\s+["']com\.android\.tools\.build:gradle[^\n]*\n/;
    if (!agpClasspath.test(gradle)) {
        console.log("Could not find the AGP classpath in app/build.gradle, skipping AppMetrica Gradle Plugin classpath");
        return;
    }

    fs.writeFileSync(appBuildGradlePath, gradle.replace(agpClasspath, "$&        " + desiredClasspath + "\n"));
    console.log("Added AppMetrica Gradle Plugin classpath to app/build.gradle");
}

function removeLegacyAppMetricaGradlePlugin (ctx) {
    if (!ctx.opts.platforms.includes('android'))
        return;

    // Older versions of this plugin referenced the AppMetrica Gradle Plugin under
    // legacy coordinates, which are no longer available in public repositories.
    // Strip them so builds keep working after plugin upgrades.
    const gradleFiles = [
        path.join(ctx.opts.projectRoot, "platforms", "android", "build.gradle"),
        path.join(ctx.opts.projectRoot, "platforms", "android", "app", "build.gradle")
    ];

    gradleFiles.forEach(gradlePath => {
        if (!fs.existsSync(gradlePath))
            return;

        const gradle = fs.readFileSync(gradlePath, "utf8");
        const updated = gradle
            .replace(/\s*classpath\s+['"\w.:-]*appmetrica-gradle-plugin['"][\s\n]*/g, "\n        ")
            .replace(/\s*apply\s+plugin:\s*['"]io\.appmetrica\.analytics\.gradle\.plugin['"][\s\n]*/g, "\n");

        if (updated !== gradle) {
            fs.writeFileSync(gradlePath, updated);
            console.log("Removed legacy AppMetrica Gradle Plugin from " + path.relative(ctx.opts.projectRoot, gradlePath));
        }
    });
}

module.exports = function (ctx) {
    androidXUpgrade(ctx);
    applyAppMetricaRepositories(ctx);
    applyAppMetricaGradlePlugin(ctx);
    removeLegacyAppMetricaGradlePlugin(ctx);
    fixIosDeploymentTarget(ctx);
    return podInstall(ctx);
};
