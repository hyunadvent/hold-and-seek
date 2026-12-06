# 크리스 스프라이트 만들기

사용자 초안(오른쪽 모습)을 보고 다시 그린 부품으로 크리스의 동작 시트를 만든다. node만 있으면 된다.

```
node tools/chris_sprite/build.js
node tools/chris_sprite/tres.js assets/characters/chris res://assets/characters/chris
```

- `chris_pal.js`: 색 (글자 하나 = 색 하나).
- `build.js`: 부품(몸 3방향, 다리, 팔, 깃발 천 3가지)과 동작별 자세. 결과는 `assets/characters/chris/`.
  - 칸 64x48, 발밑 기준점 (32, 41). 시트의 줄 = 방향 (앞, 왼쪽, 오른쪽, 뒤). 왼쪽은 오른쪽을 뒤집는다.
  - 팔과 깃발은 붙이는 점(어깨, 손)으로 놓는다. 손 위치와 깃대 끝 방향만 바꾸면 새 자세가 된다.
- `tres.js`: `chris_frames.json`으로 Godot `SpriteFrames`(`chris_frames.tres`)를 만든다. 애니메이션 이름은 `동작_방향`.
