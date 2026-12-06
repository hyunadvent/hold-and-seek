# 크리스 스프라이트 만들기

멀린의 틀(tools/merlin_sprite, 모든 영웅의 기초)을 그대로 쓰고 색과 깃발만 바꿔 크리스의 동작 시트를 만든다. node만 있으면 된다.

```
node tools/chris_sprite/build.js
node tools/chris_sprite/tres.js assets/characters/chris res://assets/characters/chris
```

- `chris_pal.js`: 색. 글자는 멀린과 같은 자리를 뜻하고 색만 크리스 것이다 (갑옷 = 멀린 옷 자리, 깃대·천 = 지팡이 자리).
- `build.js`: 몸 3방향·발·그림자는 멀린과 같고(넥타이 자리만 어두운 띠), 지팡이 대신 기울일 수 있는 깃발(천 모양 a, b, c). 결과는 `assets/characters/chris/`.
  - 칸 64x48, 발밑 기준점 (32, 41). 시트의 줄 = 방향 (앞, 왼쪽, 오른쪽, 뒤). 왼쪽은 오른쪽을 뒤집는다.
  - 팔과 깃발은 붙이는 점(어깨, 손)으로 놓는다. 손 위치와 깃대 끝 방향만 바꾸면 새 자세가 된다.
- `tres.js`: `chris_frames.json`으로 Godot `SpriteFrames`(`chris_frames.tres`)를 만든다. 애니메이션 이름은 `동작_방향`.
