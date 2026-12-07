// 탐색 전투 배경을 모두 만든다: node tools/explore_battle_bg/build.js [미리보기 폴더]
// 결과는 assets/tiles/explore_battle/ (겹 PNG, 땅 장식 시트, backgrounds.json). 설명은 그 폴더의 README.md. 모두 [임시].
'use strict';
const fs = require('fs');
const path = require('path');
const { W, OUT_DIR, Cv } = require('./common');
const Lr = require('./layers');
const { REGIONS } = require('./regions');
const decor = require('./decor');

// 지역마다 쓰는 지형 변형. 겹마다 바뀌는 것만 따로 그리고 나머지는 base를 쓴다
const VARIANTS = {
  forest: { base: '', dense: '빽빽한 숲 속', water: '호숫가', rock: '바위 지대' },
  capital: { base: '', dense: '마른 나무 숲', ruins: '무너진 건물 사이', scorched: '불탄 땅', water: '물가', red_river: '붉은 강가', bridge: '다리 위', rock: '바위 지대' },
  hell: { base: '', dunes: '모래 언덕', red_river: '붉은 강가', bridge: '다리 위', magic: '마법 건물 근처', rock: '바위 지대' },
};
const GROUND_OWN = { forest: ['dense', 'rock'], capital: ['ruins', 'rock', 'scorched', 'bridge'], hell: ['dunes', 'magic', 'rock', 'bridge'] };
const FRONT_OWN = ['bridge', 'dense'];

fs.mkdirSync(OUT_DIR, { recursive: true });
const out = { screen: [W, 304], horizon_y: 96, field: [118, 296], order: ['sky', 'far', 'ground', 'mid', 'front'], layers: {}, regions: {} };
for (const [k, v] of Object.entries(Lr.LAYOUT)) out.layers[k] = { y: v.y, h: v.h };
const cache = {};
for (const [region, vars] of Object.entries(VARIANTS)) {
  const R = REGIONS[region], files = {};
  const put = (name, cv) => { cv.save(name); cache[name] = cv; return name; };
  const base = {
    sky: put(`${region}_sky.png`, Lr.sky(R, { forest: 11, capital: 12, hell: 13 }[region])),
    far: put(`${region}_far.png`, Lr.far(R, region, { forest: 21, capital: 22, hell: 23 }[region])),
    ground: put(`${region}_ground.png`, Lr.groundLayer(region, 'base')),
    mid: put(`${region}_mid.png`, Lr.midLayer(region, 'base')),
    front: put(`${region}_front.png`, Lr.front(region, 'base')),
  };
  files.base = { name: '기본', ...base };
  for (const [variant, label] of Object.entries(vars)) {
    if (variant === 'base') continue;
    const set = { name: label, ...base, mid: put(`${region}_mid_${variant}.png`, Lr.midLayer(region, variant)) };
    if (GROUND_OWN[region].includes(variant)) set.ground = put(`${region}_ground_${variant}.png`, Lr.groundLayer(region, variant));
    if (FRONT_OWN.includes(variant)) set.front = put(`${region}_front_${variant}.png`, Lr.front(region, variant));
    files[variant] = set;
  }
  out.regions[region] = { name: R.name, variants: files };
}
Object.assign(out, decor.build());
fs.writeFileSync(path.join(OUT_DIR, 'backgrounds.json'), JSON.stringify(out, null, '\t') + '\n');
console.log('backgrounds.json');

// 미리보기: 지역·변형마다 한 장 (겹을 차례로 얹은 640x304)
const previewDir = process.argv[2];
if (previewDir) {
  fs.mkdirSync(previewDir, { recursive: true });
  for (const [region, { variants }] of Object.entries(out.regions)) for (const [variant, set] of Object.entries(variants)) {
    const cv = new Cv(304);
    for (const layer of out.order) cv.draw(cache[set[layer]], 0, out.layers[layer].y);
    cv.save(path.relative(OUT_DIR, path.join(previewDir, `${region}_${variant}.png`)));
  }
}
