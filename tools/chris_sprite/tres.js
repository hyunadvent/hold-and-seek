// <이름>_frames.json → Godot SpriteFrames(<이름>_frames.tres). 애니메이션 이름 = 동작_방향 (예: walk_front, attack_left)
// node tres.js 그림폴더 res경로 [이름(기본 chris)]  예) node tres.js assets/characters/merlin res://assets/characters/merlin merlin
const fs = require('fs'), path = require('path');
const dir = process.argv[2]; const res = process.argv[3]; // dir: 그림 폴더, res: res:// 경로
const NAME = process.argv[4] || 'chris';
const info = JSON.parse(fs.readFileSync(path.join(dir, `${NAME}_frames.json`), 'utf8'));
const [CW, CH] = info.cell;
const ext = [], sub = [], anims = [];
let n = 0;
for (const [name, a] of Object.entries(info.animations)) {
  const id = `${ext.length + 1}_${name}`;
  ext.push(`[ext_resource type="Texture2D" path="${res}/${NAME}_${name}.png" id="${id}"]`);
  const dirs = a.directions || info.directions;
  dirs.forEach((d, row) => {
    const frames = [];
    for (let i = 0; i < a.frames; i++) {
      const sid = `AtlasTexture_${++n}`;
      sub.push(`[sub_resource type="AtlasTexture" id="${sid}"]\natlas = ExtResource("${id}")\nregion = Rect2(${i * CW}, ${row * CH}, ${CW}, ${CH})\n`);
      frames.push(`{\n"duration": 1.0,\n"texture": SubResource("${sid}")\n}`);
    }
    anims.push(`{\n"frames": [${frames.join(', ')}],\n"loop": ${a.loop},\n"name": &"${name}_${d}",\n"speed": ${a.fps}.0\n}`);
  });
}
const out = `[gd_resource type="SpriteFrames" load_steps=${ext.length + sub.length + 1} format=3]\n\n${ext.join('\n')}\n\n${sub.join('\n')}\n[resource]\nanimations = [${anims.join(', ')}]\n`;
fs.writeFileSync(path.join(dir, `${NAME}_frames.tres`), out);
console.log('애니메이션', anims.length, '개, 칸', n, '개');
