const path = require("path");
const fs = require("fs");

module.exports = function (ctx) {
    // Only run for iOS platform
    if (!ctx.opts.platforms || !ctx.opts.platforms.includes('ios'))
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
        console.log(`Updated Podfile iOS deployment target to ${minRequiredIos} (before_plugin_add)`);
    }
};
