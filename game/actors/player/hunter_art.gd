extends RefCounted
## 荒城猎兵。各部件以逻辑像素绘制，面向右侧，句点是透明像素。

const INK := Color("121222")
const INDIGO := Color("292b43")
const STEEL := Color("535777")
const BRONZE := Color("995236")
const GOLD := Color("ffbf64")
const SKY := Color("73edff")
const RED := Color("de2938")
const CRIMSON := Color("821831")
const FIRE := Color("ff6044")
const PALETTE := {
	"#": INK, "d": INDIGO, "h": STEEL, "t": Color("8c91a4"), "p": Color("c8c0b9"),
	"u": Color("683729"), "a": BRONZE, "A": GOLD, "s": Color("dd8251"), "S": Color("ffbd84"),
	"v": Color("9b796d"), "w": Color("e4cbaa"), "W": Color("fff3d4"), "o": Color("f26929"),
	"r": CRIMSON, "R": RED, "!": FIRE, "T": SKY, "b": Color("223951"),
}

# 白色挑染和眉间的暖光在深色面罩上保持可辨。
const HEAD := [
	".....#...#.....",
	"...s##d##d###..",
	"...s#dhddhhd###",
	".s#dhdddhtpWdd#",
	"..#dddhtpp#hd#.",
	"s#d##dhtt#s#d#.",
	".#dhdd##sSS###.",
	"..#d#s#s#sAW#..",
	".#d#d#S#ddhh##.",
	"..###d#hd#b#d#.",
	"....#d##htdh#..",
	".....#sr####...",
	"......###......",
]

# 立领、斜挎扣与内衬。收腰保持与腰带重叠。
const JACKET := [
	"..#########...",
	".#dhhhhhdd##..",
	"#dhhhdddhww##.",
	"#hhhhddd#vww#.",
	"#hddhddA#vww#.",
	".#dhdda#dvwv#.",
	".#ddda#dhvwv#.",
	".#dda#dddvwv#.",
	".#da###Ad#vv#.",
	".#ahddddd###..",
	".#dddhhddvv#..",
	"..#######av#..",
	"..#uuaaaauu#..",
	"...########...",
]
const COLLAR := [
	".#######......",
	"#r!!RRRR####..",
	"#RRR!!RRRRR##.",
	".#rrRRR!!RRR#.",
	"...###rrRRrr#.",
	"......#####r#.",
	"...........#..",
]
const SHOULDER := [
	"..#####..",
	".#AWWww#.",
	"#Wwwwvvo#",
	"#wwvvoow#",
	"#wvoovw#.",
	"#vwvvv#..",
	".#####...",
]
const BELT := [
	"..############..",
	".#aAuuaaa#AAa#..",
	"##u##uuuu#auA#..",
	"#aaau#saau####..",
	"#aAau##du#A#....",
	"#uuu#..#ud#.....",
	".###....##......",
]
const BOOT := [
	".#aAa#...",
	".#adh#...",
	".#hd##...",
	"#ad#hd##.",
	"#dddhhtd#",
	"#########",
]
const GLOVE := [
	".####..",
	"#hddd#.",
	"#dhd##.",
	"#d#sS#.",
	".#sus#.",
	"..###..",
]
const TUCKED_COAT := [
	"..##rrrrrr##..",
	".#rRR!!!RRrr#.",
	"#rrRRRRRrrrdd#",
	"#hrhrrrddhhhd#",
	"#hhddhdddhhv#.",
	"#hdhdhda#dhv#.",
	"#dddddau#dvv#.",
	".#dhAa#ddhv#..",
	".#dua#dhddv#..",
	".#ua#dddhdv#..",
	"..#a##aaAa##..",
	"..#d#ddddad#..",
	"..#aAaaAaAa#..",
	"..#ddd#dd#d#..",
	"...########...",
]

var head := _sprite(HEAD)
var jacket := _sprite(JACKET)
var collar := _sprite(COLLAR)
var shoulder := _sprite(SHOULDER)
var belt := _sprite(BELT)
var boot := _sprite(BOOT)
var glove := _sprite(GLOVE)
var tucked_coat := _sprite(TUCKED_COAT)


static func _sprite(rows: Array) -> Texture2D:
	var width := 0
	for row: String in rows:
		width = maxi(width, row.length())
	var image := Image.create_empty(width, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if line[x] != ".":
				image.set_pixel(x, y, PALETTE[line[x]])
	return ImageTexture.create_from_image(image)
