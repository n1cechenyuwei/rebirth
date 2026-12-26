extends RefCounted
## 锈甲卫的分层甲片。铜锈和炽热的目缝在旧城灰蓝色的雾中保持可辨。

const INK := Color("141324")
const MID := Color("323044")
const IRON := Color("56586c")
const COPPER := Color("a95334")
const GILT := Color("ffbf64")
const FLAME := Color("ff5820")
const HOT := Color("fff3af")
const PALETTE := {
	"#": INK, "d": MID, "h": IRON, "s": Color("9296a0"), "S": Color("c5cec8"),
	"u": Color("552735"), "b": Color("79392e"), "c": COPPER, "a": Color("db8445"),
	"g": GILT, "f": FLAME, "!": HOT, "r": Color("ba2919"), "o": Color("ff931d"),
}

# 面甲中空，兜鍪上沿嵌有两支向前挑起的断角。
const HELM := [
	"..............#....#.",
	"...#...#####.#g#..#g#",
	"...#g##ahhhd#aa#..#a#",
	"....#aacshhd#ac###ac#",
	"...#s#achhddd#agagc#.",
	"..#shh#cdhddbb#ggc#..",
	"..#hhdddbbaaaac#b###.",
	".#dbcaaggggaggggaac#.",
	".#acb##############..",
	"#cbdd#a#d#rffo!!f#...",
	"#dddb#c#d##urfoo#....",
	"#bca##a#dd#c####c#...",
	"#ddd##b#dhdbahdd#....",
	"####..#cdhd#b#h#.....",
	".......###d#c#d#.....",
	"..........#####......",
]
const CHEST := [
	"....#############...",
	"..##aaaccbubbcbaa##.",
	".#adhhhdhhd#ddhhdha#",
	"#chsshddddd#hdshhdd#",
	"#bdhdddddbc#cbddddb#",
	".#abbbbcga#a#agcbb#.",
	".#dhdddc##g!g##cdh#.",
	".#cbbbcac#a#a#cbbc#.",
	"..#hddddcbb#bbcdd#..",
	"..#bcccbdd###dbcg#..",
	"..#hdddbcaagaaaab#..",
	"...#bbcchdd#dddh#...",
	"...#hdddbaacaacb#...",
	"....#bcbdd##ddbb#...",
	"....############....",
]
const SHOULDER := [
	"....#########..",
	"..##gggaaacca#.",
	".#gaacccbbbcac#",
	"#acdshhhdddbcb#",
	"#cbshhddddd#ub#",
	"#bu#hd#gg#d#c#.",
	"#c#ca##a###ac#.",
	"#bcbcaagggacb#.",
	"#c#dddbbbbdc#..",
	"#bcacddhhcbc#..",
	".##bcaagacb#...",
	"...########....",
]
const SKIRT := [
	"...###############...",
	"..#aabbb#cgc#bbbaa#..",
	"..#ubbb#cg!gc#bbbu#..",
	".##cbggc#cgc#ggbc##..",
	".#hhdd#dd###dd#dddh#.",
	"#cabac#hdhhhdh#cbcac#",
	"#hhdd#accbbbcca#ddhh#",
	"#bacc#dhhhddhhd#ccab#",
	"#####bacaaagaacb#####",
	"....#############....",
]
const BOOT := [
	".#cggac#....",
	".#hhdhb#....",
	".#ahddbb#...",
	".#bc#caha##.",
	"#dddhddhha#.",
	"#hhddhhddbb#",
	"############",
]
const FIST := [
	"..####..",
	".#aghh#.",
	"#ahsdhb#",
	"#chhddb#",
	"#bdddbc#",
	".#bbb##.",
	"..###...",
]

# 刀背带两个缺口，刃口材质单独着色以表现蓄力。
const BLADE := [
	"...............................###",
	"...........................####hs#",
	"......#########.####.######shhhs#.",
	"...###aacchhhd#d#hhd#hhdhhhhhhs#..",
	"###cbbcbdddddddddhhhddhddddhhs#...",
	"#agdca###ddhhddhddhdddhhdhhss#....",
	"#c#bhdhdddbdddddddddhhhssSSS#.....",
	"#achsssddhhhhhsssssSSSS#####......",
	"#csSSSSSSSSSSS#########...........",
	"##############....................",
]

var helm := _sprite(HELM)
var chest := _sprite(CHEST)
var shoulder := _sprite(SHOULDER)
var skirt := _sprite(SKIRT)
var boot := _sprite(BOOT)
var fist := _sprite(FIST)
var blade := _sprite(BLADE)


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
