// 탐색 맵 타일을 모두 만든다: node tools/explore_map_tiles/build.js
// 결과는 assets/tiles/explore/ (시트 PNG와 칸 배치 tiles.json). 칸 배치 설명은 assets/tiles/explore/README.md.
// 색과 모양은 모두 [임시] (docs/art/explore_map.md). 숲 타일 그림과 lake_shore.png는 건드리지 않는다.
'use strict';
const fs = require('fs');
const path = require('path');
const { OUT_DIR } = require('./lib');

fs.mkdirSync(OUT_DIR, { recursive: true });
const layout = {};
for (const part of ['./ground', './blocked', './river', './decor', './fog']) Object.assign(layout, require(part).build());
fs.writeFileSync(path.join(OUT_DIR, 'tiles.json'), JSON.stringify(layout, null, '\t') + '\n');
console.log('tiles.json');
