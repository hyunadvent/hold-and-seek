class_name ForestTiles
## 메르카나의 숲 타일 그림(사용자 제공)에서 여러 화면이 함께 쓰는 것: 그림, 나무 조각 자리, 풀밭 색.
## 탐색 맵(ExploreMap)과 성채 그림(FortressArt)이 함께 쓴다. 다른 스크립트에 기대지 않는다
## (성채 그림은 디펜스 쪽에서도 쓰여서, 탐색 맵을 거치면 스크립트가 서로를 기다리게 된다).

const SHEET: Texture2D = preload("res://assets/tiles/mercana_forest/sheet.png")
## 타일 그림 안의 나무 자리 (도트 단위). tools/explore_map/import_forest_tiles.gd가 찾은 물체 상자다.
const PINE_BIG: Rect2i = Rect2i(1, 42, 18, 29)
const PINE_LAYERED: Rect2i = Rect2i(21, 44, 18, 27)
const TREE_TWISTED: Rect2i = Rect2i(40, 49, 17, 22)
const PINE_SMALL: Rect2i = Rect2i(58, 53, 10, 17)
const TREE_OAK: Rect2i = Rect2i(80, 49, 15, 19)
const TREES: Array[Rect2i] = [PINE_BIG, PINE_LAYERED, PINE_SMALL, TREE_OAK,
		PINE_BIG, TREE_TWISTED, PINE_SMALL, PINE_LAYERED]
## 타일 그림에서 잰 풀밭 색.
const GRASS: Color = Color("b8e03d")
const GRASS_DARK: Color = Color("9cc43a")
const GRASS_LIGHT: Color = Color("d6eb3d")
const FLOWERS: Array[Color] = [Color("fff5eb"), Color("f08cb4"), Color("ffe047"), Color("8cb4ff")]
