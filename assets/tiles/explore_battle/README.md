# 탐색 전투 배경 (횡스크롤) [임시]

`node tools/explore_battle_bg/build.js [미리보기 폴더]`가 만든다. 기준은 `docs/art/explore_battle.md` 2~4장이다.
색은 탐색 맵 타일(`assets/tiles/explore/`)과 같은 지역 색을 쓴다. 생김새와 색은 모두 [임시]다.
칸 배치와 파일 이름은 `backgrounds.json`에 있다. 미리보기 폴더를 주면 지역·변형마다 겹을 모두 얹은 640x304 그림을 만든다.

## 겹 (화면 640x304 기준. 지평선 y 96, 싸우는 땅 y 118~296)

모든 겹은 가로 640px이고 가로로 이어 붙일 수 있다 (왼쪽 끝과 오른쪽 끝이 이어진다). 아래 순서로 얹는다.

| 순서 | 겹 | 화면 y | 높이 | 내용 |
|---|---|---|---|---|
| 1 | `sky` | 0 | 112 | 하늘 경사, 왼쪽 위 해 빛, 구름 띠 (불투명) |
| 2 | `far` | 16 | 88 | 먼 실루엣 두 줄. 지평선 쪽은 안개로 흐리다 (위는 투명) |
| 3 | `ground` | 96 | 208 | 싸우는 땅 띠 (불투명). 위(먼 곳)일수록 무늬가 납작하고 흐리다. 아래 8px은 스킬바에 가린다 |
| 4 | `mid` | 0 | 126 | 가운데 겹 (투명 바탕). 물체는 y 약 120에 선다. 땅 띠 위쪽(y 96~122)을 덮는 물 띠·난간도 여기에 있다 |
| 5 | `front` | 274 | 30 | 앞 겹 (투명 바탕, 그늘진 색, 대비 낮음). 풀잎·돌이 대부분 아래 10px에 있다 |

- 가운데 겹은 땅 띠 위에 얹는다 (물체 밑동이 땅 위에 서야 한다). 영웅·몬스터는 가운데 겹 위, 앞 겹 아래에 그린다.
- 앞 겹은 영웅과 몬스터의 발을 거의 가리지 않게 낮게 그렸다. 더 가려지면 알파를 낮추거나 빼도 된다.
- 지금 전투 화면은 움직이지 않는다. 나중에 화면이 옆으로 움직이면 [임시] 시차 배율: 하늘 0.05, 먼 겹 0.2, 가운데 겹 0.6, 땅 1, 앞 겹 1.2.

## 지역과 지형 변형

파일 이름은 `<지역>_<겹>.png`(기본)와 `<지역>_<겹>_<변형>.png`(그 변형에서 바뀐 겹)다.
`backgrounds.json`의 `regions.<지역>.variants.<변형>`에 다섯 겹의 파일이 모두 적혀 있다 (바뀌지 않은 겹은 기본 파일).

| 지역 | 변형 (바뀌는 겹) |
|---|---|
| `forest` 메르카나의 숲 | `base` 전나무와 흙길 · `dense` 빽빽한 숲 속 (mid, ground, front) · `water` 호숫가 (mid) · `rock` 바위 지대 (mid, ground) |
| `capital` 잃어버린 수도 | `base` 무너진 성벽 토막·마른 나무·수레 · `dense` 마른 나무 숲 (mid, front) · `ruins` 무너진 건물 사이 (mid, ground: 깨진 판석) · `scorched` 불탄 땅 (mid: 그을린 벽·탄 나무·연기, ground: 재와 불씨) · `water` 물가 (mid) · `red_river` 붉은 강가 (mid) · `bridge` 다리 위 (mid: 뒤 난간, ground: 다리 판석, front: 앞 난간) · `rock` 바위 지대 (mid, ground) |
| `hell` 헬그림 | `base` 뾰족한 붉은 바위·죽은 나무 · `dunes` 모래 언덕 (mid, ground: 모래와 바람 무늬, 뼈) · `red_river` 붉은 강가 (mid) · `bridge` 다리 위 (mid, ground, front) · `magic` 마법 건물 근처 (mid: 마법 탑·수정, ground: 검은 판석과 보랏빛 돌) · `rock` 바위 지대 (mid, ground) |

변형 고르기 제안 [임시] (전투가 난 칸 둘레 몇 칸의 `ExploreMapData.Terrain`으로, 위에서부터 먼저 맞는 것):

1. 그 칸이 다리(BRIDGE) → `bridge`
2. 둘레에 붉은 강(RED_RIVER) → `red_river`
3. 둘레에 호수(LAKE)나 맵 데이터 water → `water` (헬그림은 없음 → `base`)
4. 둘레에 마법 건물(MAGIC) → `magic` (헬그림만)
5. 둘레에 무너진 건물·성벽(RUIN, WALL_RUIN)이나 돌길(PAVED, 수도) → `ruins` (수도만)
6. 둘레에 바위·동굴(ROCK, CAVE) → `rock`
7. 그 칸이 모래·모래 언덕(SAND, DUNE) → `dunes` (헬그림만)
8. 그 칸이 불탄 땅·부서진 무기(SCORCHED, DEBRIS) → `scorched` (수도만)
9. 둘레 대부분이 나무(FOREST) → `dense`
10. 그 밖 → `base`

지역에 없는 변형이 골라지면 `base`를 쓴다.

## 땅 장식 `<지역>_decor.png` (아래 가운데 기준)

`backgrounds.json`의 `decor.<지역>.rects`는 `[x, y, w, h]`다. 싸우는 땅(y 118~296) 위에 좌표 시드로 드문드문 놓는다.
멀수록(위일수록) 작게 보이지는 않으니, 위쪽에는 작은 것(돌, 자국)을, 아래쪽에 큰 것을 두면 자연스럽다.

- 공통: `mark_trample`(짓밟힌 자국), `mark_scorch`(탄 자국), `mark_crack`(금), `mark_blood`(핏자국), `stone_a`·`stone_b`·`stone_c`, `bones`, `skull`,
  `sword_stuck`(꽂힌 칼), `spear_broken`, `shield_lying`, `arrows_stuck`, `helmet`. 돌과 뼈는 지역 색이다.
- 숲: `root`(뿌리), `leaves`(낙엽), `mushroom`.
- 수도: `rubble`(돌 더미), `pot_broken`, `banner_fallen`(쓰러진 깃발).
- 헬그림: `shard`(검은 돌 조각), `crystal_shard`, `ember_rock`(불씨 품은 돌).
