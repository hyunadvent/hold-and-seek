// 지역 색 (탐색 맵 타일과 같은 지역 색. 하늘·먼 겹은 해 질 녘으로 흐리게) [임시]
'use strict';
const { hex, ramp } = require('./common');
const PAL = require('../explore_map_tiles/lib').PAL;
const FOREST = require('../explore_map_tiles/lib').FOREST;
const pr = (r) => r.map((c) => [c[0], c[1], c[2], 255]);

const REGIONS = {
  forest: {
    name: '메르카나의 숲',
    sky: ramp('5b706e', '6c8580', '819a90', '98ae9f', 'b3c3a9'),
    horizon: hex('b3c3a9'), glow: hex('e2d6a8'),
    farBack: hex('91a796'), farFront: hex('6f8a78'),
    leaf: ramp('203c48', '305868', '407878', '50a088', '70c880'),
    trunk: pr(PAL.wood).slice(0, 4),
    ground: ramp('5f8a2e', '7fae35', '9cc43a', 'b8e03d', 'cfe36a'),
    dirt: ramp('7a5c22', '8a6a24', 'b88f29', 'd09a48', 'e0b070'),
    stone: ramp('4f5248', '7a7a66', 'b8ada3', 'ebebd6'),
    moss: ramp('5f8a2e', '7fae35'),
    outline: hex('293d47'),
    water: ramp('256f96', '2f95c0', '3db8e0', '7fd3ef', 'ebebd6'),
  },
  capital: {
    name: '잃어버린 수도',
    sky: ramp('615f66', '78757a', '918b86', 'aba194', 'c6b99f'),
    horizon: hex('c6b99f'), glow: hex('ead2a0'),
    farBack: hex('a39b8e'), farFront: hex('858078'),
    leaf: pr(PAL.dry).slice(2, 6),
    trunk: pr(PAL.wood).slice(0, 4),
    ground: pr(PAL.dry).slice(0, 5),
    dirt: pr(PAL.dryDirt).slice(0, 5),
    stone: pr(PAL.stone).slice(1, 7),
    moss: pr(PAL.dry).slice(1, 3),
    outline: hex('2b2a2e'),
    water: ramp('256f96', '2f95c0', '3db8e0', '7fd3ef', 'ebebd6'),
  },
  hell: {
    name: '헬그림',
    sky: ramp('2a1216', '451a1d', '682722', '8c3c2c', 'ac5738'),
    horizon: hex('ac5738'), glow: hex('e8884a'),
    farBack: hex('6c2e27'), farFront: hex('3c1b1f'),
    leaf: pr(PAL.black).slice(1, 5),
    trunk: pr(PAL.black).slice(0, 4),
    ground: pr(PAL.red).slice(0, 6),
    dirt: pr(PAL.red).slice(0, 5),
    stone: pr(PAL.redRock),
    black: pr(PAL.black),
    moss: pr(PAL.red).slice(1, 3),
    outline: hex('24141c'),
  },
};
const SHARED = {
  sand: pr(PAL.sand), black: pr(PAL.black), river: pr(PAL.river), magic: pr(PAL.magic), crystal: pr(PAL.crystal),
  ash: pr(PAL.ash), ember: pr(PAL.ember), wood: pr(PAL.wood), metal: pr(PAL.metal), bone: pr(PAL.bone), blood: pr(PAL.blood),
  banner: pr(PAL.banner), stoneCapital: pr(PAL.stone),
};
module.exports = { REGIONS, SHARED, FOREST };
