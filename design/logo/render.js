const sharp = require('sharp');
const fs = require('fs');
const P = 'D:/BCA/SEM-6/StudyMateAI';
const res = `${P}/android/app/src/main/res`;
const dens = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
const png = (svg, size, file) => sharp(svg, { density: 300 }).resize(size, size).png().toFile(file);
(async () => {
  for (const [d, m] of Object.entries(dens)) {
    const dir = `${res}/mipmap-${d}`;
    await png('logo_round.svg', 48 * m, `${dir}/ic_launcher.png`);              // legacy icon
    await png('foreground.svg', 108 * m, `${dir}/ic_launcher_foreground.png`);  // adaptive foreground
    await png('bg_full.svg', 108 * m, `${dir}/ic_launcher_background.png`);     // adaptive background
  }
  fs.mkdirSync(`${P}/assets/images`, { recursive: true });
  await png('logo_round.svg', 512, `${P}/assets/images/logo.png`);              // in-app logo
  await png('logo_round.svg', 1024, 'preview.png');
  console.log('done');
})();
