// 자료 묶음(Tiny RPG Character Asset Pack)의 몬스터 그림 → Godot SpriteFrames (assets/monsters/<이름>_frames.tres).
// node tools/monster_sprite/tres.js
// 묶음 그림은 칸 100x100, 오른쪽을 보는 옆모습 한 방향뿐이다. 애니메이션 이름은 idle, walk, attack.
// 묶음 폴더 전체는 저장소에 넣지 않는다. 게임에서 쓰는 몬스터(local: true)는 쓰는 그림만 assets/monsters/<이름>/에 복사해
// 커밋한다 (사용자 결정 2026-12-07, 스킬 아이콘과 같은 방식). 새로 받은 저장소에서도 몬스터가 보이게 하려는 것이다.
// 복사본을 다시 만들려면 묶음 폴더가 있어야 한다 (orc_archer.js, directions.js를 먼저 돌린다). local이 아닌 몬스터는 묶음 자리를 가리킨다.
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..', '..');
const P1 = 'res://assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Characters(100x100 split)';
const P2 = 'res://assets/Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A/Characters(100x100 split)';
const C = 100;
// 이름: { 폴더, 파일 앞이름, 동작: [파일 뒷이름, 칸 수, fps, 되풀이] }
// 칸 수는 그림 너비(100칸씩)를 읽어 정한다. 그림을 못 찾을 때만 적어 둔 칸 수를 쓴다 (방향마다 칸 수가 다를 수 있다: 쓰러짐 앞모습 7, 옆모습 4).
// dirs가 있으면 방향별 동작도 넣는다: <동작>_right, <동작>_left, <동작>_front (directions.js가 그 폴더에 만든 그림).
const MONSTERS = {
  orc: { local: true, dir: `${P1}/Orc/Orc with shadows`, base: 'Orc', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack01', 6, 12, false] } },
  soldier: { local: true, dir: `${P1}/Soldier/Orc face with shadows`, base: 'Soldier', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack03', 9, 14, false] } }, // 활 쏘기. 얼굴을 오크로 바꾼 그림 (orc_archer.js로 먼저 만든다)
  orc_archer: { local: true, dir: `${P1}/Soldier/Orc archer directions`, dirs: `${P1}/Soldier/Orc archer directions`, base: 'Orc_Archer', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack01', 9, 14, false], death: ['Death', 4, 10, false] } }, // 디펜스 원거리 몬스터. 색을 낮춘 오크 궁수 (orc_archer.js → directions.js 다음). 쏘는 칸은 7번(0부터), death_front는 부서지는 7칸
  demon: { local: true, dir: `${P2}/Demon_A/Demon_A with shadows`, dirs: `${P2}/Demon_A/Demon_A directions`, base: 'Demon_A', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack01', 7, 12, false], death: ['Death', 4, 10, false] } }, // death_front는 부서지는 7칸 (directions.js)
  // 성채 보스: 칸 200x200 (directions.js가 2배로 키운다, 발 기준점 (100, 114)). 묶음 그림이 아니라 directions.js가 assets/monsters/fortress_boss/에 바로 만든다 (방향 없는 그림 = 오른쪽).
  fortress_boss: { cell: 200, dir: 'res://assets/monsters/fortress_boss', dirs: 'res://assets/monsters/fortress_boss', base: 'Fortress_Boss', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack01', 7, 12, false], slam: ['Attack02', 9, 10, false], death: ['Death', 7, 10, false] } }, // slam: 양손 내려치기 (근접, 4번 칸이 내려치는 순간)
  blood_monster: { local: true, dir: `${P2}/Blood Monster_A/Blood Monster_A with shadows`, dirs: `${P2}/Blood Monster_A/Blood Monster_A directions`, base: 'Blood Monster_A', anims: { idle: ['Idle', 6, 8, true], walk: ['Walk', 8, 10, true], attack: ['Attack01', 8, 12, false], death: ['Death', 4, 10, false] } }, // death_front는 부서지는 7칸 (directions.js)
};
const OUT = path.join(ROOT, 'assets', 'monsters');
fs.mkdirSync(OUT, { recursive: true });
for (const [name, m] of Object.entries(MONSTERS)) {
  const ext = [], sub = [], anims = [];
  let n = 0;
  const list = [];
  for (const [anim, [file, count, fps, loop]] of Object.entries(m.anims)) {
    list.push([anim, `${m.dir}/${m.base}_${file}.png`, count, fps, loop]);
    if (m.dirs) for (const d of ["right", "left", "front"]) list.push([`${anim}_${d}`, `${m.dirs}/${m.base}_${file}_${d}.png`, count, fps, loop]);
  }
  if (m.local) {
    const dst = path.join(OUT, name);
    fs.mkdirSync(dst, { recursive: true });
    for (const item of list) {
      const src = path.join(ROOT, item[1].replace('res://', ''));
      const file = path.basename(src).replace(/ /g, '_');
      fs.copyFileSync(src, path.join(dst, file));
      item[1] = `res://assets/monsters/${name}/${file}`;
    }
  }
  const widthOf = (res) => { try { return fs.readFileSync(path.join(ROOT, res.replace('res://', ''))).readUInt32BE(16); } catch { return 0; } };
  for (const [anim, file, given, fps, loop] of list) {
    const cell = m.cell || C, count = Math.floor(widthOf(file) / cell) || given;
    const id = `${ext.length + 1}_${anim}`;
    ext.push(`[ext_resource type="Texture2D" path="${file}" id="${id}"]`);
    const frames = [];
    for (let i = 0; i < count; i++) {
      const sid = `AtlasTexture_${++n}`;
      sub.push(`[sub_resource type="AtlasTexture" id="${sid}"]\natlas = ExtResource("${id}")\nregion = Rect2(${i * cell}, 0, ${cell}, ${cell})\n`);
      frames.push(`{\n"duration": 1.0,\n"texture": SubResource("${sid}")\n}`);
    }
    anims.push(`{\n"frames": [${frames.join(', ')}],\n"loop": ${loop},\n"name": &"${anim}",\n"speed": ${fps}.0\n}`);
  }
  const out = `[gd_resource type="SpriteFrames" load_steps=${ext.length + sub.length + 1} format=3]\n\n${ext.join('\n')}\n\n${sub.join('\n')}\n[resource]\nanimations = [${anims.join(', ')}]\n`;
  fs.writeFileSync(path.join(OUT, `${name}_frames.tres`), out);
  console.log(name, '애니메이션', anims.length, '칸', n);
}
