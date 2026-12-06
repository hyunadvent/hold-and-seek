# 멀린 스프라이트 만들기

사용자 초안(오른쪽 모습, 앞쪽 손에 지팡이)을 보고 다시 그린 부품으로 멀린의 동작 시트를 만든다. node만 있으면 된다.

```
node tools/merlin_sprite/build.js
node tools/chris_sprite/tres.js assets/characters/merlin res://assets/characters/merlin merlin
```

- `merlin_pal.js`: 색 (글자 하나 = 색 하나).
- `build.js`: 부품(몸 3방향, 발, 지팡이, 지팡이 쥔 팔)과 동작별 자세. 결과는 `assets/characters/merlin/`.
  - 오른쪽 = 초안 그대로, 왼쪽 = 뒤집기, 앞·뒤 = 초안을 바탕으로 새로 그림 (앞 머리는 좌우 대칭, 몸통은 초안을 뒤집음).
  - 칸·기준점·시트 줄 순서는 크리스와 같다 (64x48, 발밑 (32, 41), 앞·왼쪽·오른쪽·뒤).
  - 지팡이는 쥔 곳(손)과 위 끝 방향으로 놓는다. 공격·스킬 때 보석 둘레에 빛(glow)이 난다.
- 동작: idle 2칸, walk 4칸, attack(마나 볼) 4칸, skill(익스플로젼) 6칸, hurt 2칸, death 3칸(옆), climb 2칸(위에서 본 모습, 영웅 5명이 `tools/chris_sprite/climb_top.js`를 함께 쓴다).
