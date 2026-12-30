using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>
/// Costumes: what Clawd wears over the rectangles of the scene. Pictures are
/// rows of letters on a grid twice as fine as the scene's, each letter a colour,
/// a dot see-through, and 1 the brush colour of that leg.
/// </summary>
public sealed class Costume
{
    public string Id, Title, Tips;
    public Dictionary<char, int> Colors;
    /// <summary>Edge is a line around the legs, Bar joins two of them; a dot is none.</summary>
    public char Eye, Limb, Edge = '.', Bar = '.';
    public int CoreY, LensY;
    public string[] Body, Lens, Leg, Hand;
    public string[][] Core;
    /// <summary>What he has with him in a mood, counted from the corner of his body, some of it instead of his laptop.</summary>
    public sealed class Prop { public bool IsInstead; public int X, Y; public string[] Hand, Rows; }
    public Dictionary<Mood, Prop> Props;

    /// <summary>Only his own colour changes. A glint runs over the two he earns.</summary>
    public sealed class Shades { public int Base, Light, Dark; public int? Glint; }
    public Shades Paint;
    /// <summary>The level from which he may keep it.</summary>
    public int Needs;

    static Costume Painted(string id, string title, int main, int light, int dark, int? glint = null, int needs = 0)
    {
        return new Costume { Id = id, Title = title, Paint = new Shades { Base = main, Light = light, Dark = dark, Glint = glint }, Needs = needs };
    }

    public static readonly Costume[] Paints =
    {
        Painted("blue", "Blau", 0x5b9df0, 0x8fc0ff, 0x3f7bc9),
        Painted("green", "Grün", 0x5fbf6b, 0x93e09c, 0x43994f),
        Painted("pink", "Rosa", 0xf28ab8, 0xffb8d6, 0xd16696),
        Painted("purple", "Lila", 0xa67df0, 0xc9adff, 0x8058c9),
        Painted("teal", "Türkis", 0x3fc1b5, 0x7fe3da, 0x2a968c),
        Painted("gold", "Gold", 0xf7c531, 0xffe89a, 0xd1951a, 0xfff3c4, 5),
        Painted("diamond", "Diamant", 0xb9ecff, 0xffffff, 0x7cc6ea, 0xffffff, 10),
    };

    public static readonly Costume Original = new Costume { Id = "original", Title = "Original" };

    public static Costume[] All { get { return every; } }
    static readonly Costume[] old =
    {
        Original,
        new Costume
        {
            Id = "mathe", Title = "Mathe", Tips = "KKKK",
            Colors = new Dictionary<char, int>
            {
                { 'K', 0x17171c }, { 'W', 0xffffff }, { 'S', 0x8b8f9a }, { 'O', 0xd97757 },
            },
            Eye = 'W', Limb = 'K', Edge = 'W', Bar = 'K',
            CoreY = 2, LensY = 5,
            Body = new[]
            {
                "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
                "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
                "WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW",
                "WKKWKWKWKKKKKKKKKKKKKKKWWWKKSKKW",
                "WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW",
                "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
                "WKWWWKKKKKKKKKKKKKKKKKKKKKKKWWKW",
                "WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
                "WKKWKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
                "WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
                "WKWWWKKKKKKKKKKKKKKKKKKKKKKWWKKW",
                "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
                "WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW",
                "WKSKKOWWWOOOOOOOOOOOOOOOWWOKKSKW",
                "WKKKKOWOOOWWWOWWOWOOOWWOOWOKKKKW",
                "WKSKKOWWOOOOOOWOWOWOWOOOWOOKKSKW",
                "WKKKKOWOOOWWWOWOWOWOWOOOWWOKKKKW",
                "WKSKKOWWWOOOOOWOWOWOOWWOOOOKKSKW",
                "WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW",
                "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
            },
            Lens = new[]
            {
                "KKKKKK",
                "KKKKKK",
                "KKKKKK",
                "KKKKKK",
                "KKKKKK",
                "KKKKKK",
                "KKKKKK",
            },
            Leg = new[]
            {
                "KKKK",
                "KKKK",
                "KKKK",
                "KKKK",
                "KKKK",
                "KKKK",
            },
            Hand = new[]
            {
                "WWWWWWWW",
                "WKKKKKKK",
                "WWWWWKKK",
                "WKKKKKKK",
                "WWWWWKKK",
                "WKKKKKKK",
                "WWWWWWWW",
                "........",
            },
            Core = new[]
            {
                new[]
                {
                    "..WWWWWW..",
                    ".WWWWWWWW.",
                    "WWKKKKKKWW",
                    "WWWKWWKWWW",
                    "WWWKWWKWWW",
                    "WWWKWWKKWW",
                    "WWWWWWWWWW",
                    ".WWWWWWWW.",
                    "..WWWWWW..",
                },
                new[]
                {
                    "..WWWWWW..",
                    ".WWWWWWWW.",
                    "WWKKKKKKWW",
                    "WWWKWWKWWW",
                    "WWWKWWKWWW",
                    "WWWKWWKKWW",
                    "WWWWWWWWWW",
                    ".WWWWWWWW.",
                    "..WWWWWW..",
                },
            },
        },
        new Costume
        {
            Id = "mechanik", Title = "Mechanik", Tips = "SSSS",
            Colors = new Dictionary<char, int>
            {
                { 'D', 0x23262d }, { 'M', 0x6d7481 }, { 'S', 0xa3aab5 }, { 'L', 0xdfe3e8 }, { 'O', 0xf0641e }, { 'K', 0x101114 },
            },
            Eye = 'K', Limb = 'S',
            CoreY = 1, LensY = 4,
            Body = new[]
            {
                "LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
                "LDDDDDSDDDDDDDDDDDDDDDDDDSDDDDDL",
                "LDSDDDDDDDSDDDDDDDDDDSDDDDDDDSDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
                "LDSDDDDDDDDDDDDDDDDDDDDDDDDDDSDL",
                "LDDDDDDDDDDDLDDDDDDDDDDDDDDSDDDL",
                "LDDDSDDDDLLLLDLDDDDMDDDDSSSSDSDL",
                "LDSSSSSDDDLLLLLDDMMMMMDDDSSSSSDL",
                "LDSSSSSDLLLDDLLDDMMMMMDSSSDDSSDL",
                "LSSSDSSSDLLDDLLLMMMDMMMDSSDDSSSL",
                "LDSSSSSDDLLLLLDDDMMMMMDDSSSSSDDL",
                "LDSSSSSDDLDLLLLDDMMMMMDDSDSSSSDL",
                "LDDDSDDDDDDLDDDDDDDMDDDDDDSDDDDL",
                "LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
            },
            Lens = new[]
            {
                "...MMMM...",
                ".MMLLLLMM.",
                ".MLLLLLLM.",
                "MLLLLLLSSM",
                "MLLLLLSSSM",
                "MLLLLSSSSM",
                "MLLLSSSSSM",
                ".MLSSSSSM.",
                ".MMSSSSMM.",
                "...MMMM...",
            },
            Leg = new[]
            {
                "MMMM",
                "LLLL",
                "MMMM",
                "LLLL",
                "MMMM",
                "SSSS",
            },
            Hand = new[]
            {
                ".LLL....",
                "LLSLL...",
                "L...SS..",
                "....SSSS",
                "....SSSS",
                "L...SS..",
                "LLSSL...",
                ".LLL....",
            },
            Core = new[]
            {
                new[]
                {
                    "....OOO....",
                    ".OO.OOO.OO.",
                    ".OOOOOOOOO.",
                    "..OODDDOO..",
                    "OOODDODDOOO",
                    "OOODOLODOOO",
                    "OOODDODDOOO",
                    "..OODDDOO..",
                    ".OOOOOOOOO.",
                    ".OO.OOO.OO.",
                    "....OOO....",
                },
                new[]
                {
                    "..OOO.OOO..",
                    "..OOOOOOO..",
                    ".OOOOOOOOO.",
                    "OOOODODOOOO",
                    "OOODDODDOOO",
                    "..OOOLOOO..",
                    "OOODDODDOOO",
                    "OOOODODOOOO",
                    ".OOOOOOOOO.",
                    "..OOOOOOO..",
                    "..OOO.OOO..",
                },
            },
        },
        new Costume
        {
            Id = "gogh", Title = "Van Gogh", Tips = "YBOA",
            Colors = new Dictionary<char, int>
            {
                { 'B', 0x2f5fc4 }, { 'H', 0x6ea6ea }, { 'N', 0x17306e }, { 'C', 0xf1e7b8 }, { 'Y', 0xf6c22d }, { 'P', 0xfbe98a }, { 'A', 0xa9d6f5 }, { 'O', 0xee6a2c }, { 'Q', 0xf9b27c }, { 'T', 0x8a5a2b }, { 'S', 0xc9ced6 }, { 'K', 0x141a3a },
            },
            Eye = 'K', Limb = 'Y',
            CoreY = 1, LensY = 4,
            Body = new[]
            {
                "NNYYYYYNNNYYYNNNNNYYYYYYNNNYYYNN",
                "NHHHPPBBBBBBBBBBBBBBPPNNNNNNBBBN",
                "NHBBBBBBBBBBBBBBBBBNNNNNNBBBBBBN",
                "YBBNNNNNNBBBBBBBBBBNNBBBBBHHHHHY",
                "YNNNNNNBBBBBBBBBBBBBBBBBHHHHHHBY",
                "YBBBBBBBBBHHHHHBBBBBBBBBBHHBBBBY",
                "NBBBBBBBBHHHHHHBBBBBBBBBBBBBBBBN",
                "NHBBBBBBBBBBBBBBBBNNNNNNNBBBBBBN",
                "NBBBBBNNNNNNBBBBBBBBBNNNBBBBBHHN",
                "NBBBBBBNNNNNNBBBBBBBBBBBBBBBBBHN",
                "NBBBBBBBBBBBBBBBBHHHHHHHBBBBBBBN",
                "NBBBBHHHHHHBBBBBBBBBBHHBBBBBNNNN",
                "NBBBBBHHHHHBBBBBNNNBBBBBBBBBBNNN",
                "NBBCCCCBBBHHHHBNNCCCCBBBHHHHBBBN",
                "YBCNNNNCBHBBBBHBCNNNBCBHBHHHHBBY",
                "YNCNCCBCBHBCCBHBCBCCBCBHHCCHHBBY",
                "NNCBBCBBHHHHCHBBCBBCBBBHHHCBBBBN",
                "NBBCCCHHHHCCCBBBBCCCBBBBCCCBNNNN",
                "NBBBHHHHBBBBBNNNNBBBBBBBBBNNNNNN",
                "NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN",
            },
            Lens = new[]
            {
                "...AAAA...",
                ".AAYYYYAA.",
                ".AYYPPYYA.",
                "AYYPPPPYYA",
                "AYPPPPPPYA",
                "AYPPPPPPYA",
                "AYYPPPPYYA",
                ".AYYPPYYA.",
                ".AAYYYYAA.",
                "...AAAA...",
            },
            Leg = new[]
            {
                "TTTT",
                "TTTT",
                "SSSS",
                "1111",
                "1111",
                "1111",
            },
            Hand = new[]
            {
                "NYYN....",
                ".NYYN...",
                "..NYYN..",
                "..NYYYN.",
                "..NYYYN.",
                "..NYYN..",
                ".NYYN...",
                "NYYN....",
            },
            Core = new[]
            {
                new[]
                {
                    "...QQQQ...",
                    ".QQQQQQQO.",
                    ".QOOOOOQQ.",
                    "QOOOOOOQQO",
                    "QOOQQOOQQO",
                    "QOOQOOOQQO",
                    "QOOQQQQQQO",
                    ".OOOQQQQO.",
                    ".QOOOOOOO.",
                    "...OOOO...",
                },
                new[]
                {
                    "...OOOO...",
                    ".OQQQQQOO.",
                    ".QQQQQQQO.",
                    "QQOOOOQQOO",
                    "QQOOOOQQOO",
                    "QQOOQOQQOO",
                    "QQOOQQQOOO",
                    ".QOOOOOOO.",
                    ".QQOOOOOQ.",
                    "...QQQQ...",
                },
            },
        },
        new Costume
        {
            Id = "code", Title = "Code", Tips = "GGGG",
            Colors = new Dictionary<char, int>
            {
                { 'K', 0x06180e }, { 'G', 0x3be57f }, { 'D', 0x1b7a45 }, { 'W', 0xf2fff6 }, { 'O', 0xd97757 },
            },
            Eye = 'W', Limb = 'G',
            CoreY = 2, LensY = 5,
            Body = new[]
            {
                "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKGGGKGGGGKGKKKKKKKKKKWWKGGGKGKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKKGGKGGGKKKKKKKKKKKKKKGGGKGGKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKGGKKKKKKKKGKKKKKKGKKKKKKKKGGKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKKGKKKKKKKKKKKKKKKKKKKKKKKGGKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKGGKKKKKKKKGKKKKKKGGKKKKKKKGKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKWWWWKGGGGGGGKGGGKGGKGGGGKKKKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKKOOOOOOOOOKOKOOOOOOKGGGGGKKKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKKWWWKGGGGKGKDDDDDDDDDDDDDDDKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
                "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
            },
            Lens = new[]
            {
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
                "KKKKKKKK",
            },
            Leg = new[]
            {
                "GGDK",
                "GGDK",
                "GGDK",
                "GGDK",
                "GGDK",
                "GGDK",
            },
            Hand = new[]
            {
                "GGGG....",
                "...GG...",
                "...GG...",
                "....GGGG",
                "....GGGG",
                "...GG...",
                "...GG...",
                "GGGG....",
            },
            Core = new[]
            {
                new[]
                {
                    "....O....",
                    ".O..O..O.",
                    "..O.O.O..",
                    "...OOO...",
                    "OOOOOOOOO",
                    "...OOO...",
                    "..O.O.O..",
                    ".O..O..O.",
                    "....O....",
                },
                new[]
                {
                    "...O.O...",
                    "...O.O...",
                    "OO.O.O.OO",
                    "..OOOOO..",
                    "...OOO...",
                    "..OOOOO..",
                    "OO.O.O.OO",
                    "...O.O...",
                    "...O.O...",
                },
            },
        },
        new Costume
        {
            Id = "boxer", Title = "Boxer", Tips = "KKKK",
            Colors = new Dictionary<char, int>
            {
                { 'S', 0xd97757 }, { 'R', 0xe23b3b }, { 'D', 0x7a1a1f }, { 'W', 0xffffff }, { 'G', 0xd9a520 }, { 'Y', 0xffd75a }, { 'B', 0x2f5fd0 }, { 'K', 0x18181b },
            },
            Eye = 'K', Limb = 'S',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
                "DRRRSSSSSSSGGGGGGGGGGSSSSSSSRRRD",
                "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
                "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
                "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
                "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
                "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
                "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
            },
            Lens = new[]
            {
                "..",
            },
            Leg = new[]
            {
                "SSSS",
                "SSSS",
                "RRRR",
                "RWWR",
                "RRRR",
                "1111",
            },
            Hand = new[]
            {
                ".DRRRR..",
                "DRRRRRWW",
                "RRRRRRWW",
                "RRRRRRWW",
                "RRRRRRWW",
                "DRRRRRWW",
                ".DDDDD..",
                "........",
            },
            Core = new[]
            {
                new[]
                {
                    "...Y...",
                    "..YYY..",
                    "YYYYYYY",
                    ".YYYYY.",
                    ".Y...Y.",
                },
                new[]
                {
                    "...W...",
                    "..WWW..",
                    "WWWWWWW",
                    ".WWWWW.",
                    ".W...W.",
                },
            },
        },
        new Costume
        {
            Id = "weihnachten", Title = "Weihnachtsmann", Tips = "KKKK",
            Colors = new Dictionary<char, int>
            {
                { 'R', 0xd7263d }, { 'D', 0x7e1022 }, { 'W', 0xffffff }, { 'C', 0xd9dde6 }, { 'K', 0x1a1a1f }, { 'P', 0xf7a8b0 }, { 'L', 0x2e9e4f }, { 'G', 0xf2c230 },
            },
            Eye = 'K', Limb = 'R',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
                "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
                "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
                "DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
                "DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD",
                "DRWWWWWWWWWWWWWWWWWWWWWWWWWWWWRD",
                "DWWWWWWWWWWWDDDDDDDDWWWWWWWWWWWD",
                "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
                "DCWWWWWWWWWWWWWWWWWWWWWWWWWWWWCD",
                "DRCWWWWCWWWWWWCWWWWWWCWWWWWWCRRD",
                "DRRCWWCRRCWWWCRRCWWWCRRCWWWCRRRD",
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
            },
            Lens = new[]
            {
                "..........",
                "..........",
                "..........",
                "..........",
                "..........",
                "..........",
                "..........",
                "PP......PP",
                ".PP....PP.",
            },
            Leg = new[]
            {
                "RRRR",
                "RRRR",
                "WWWW",
                "KKKK",
                "KKKK",
                "1111",
            },
            Hand = new[]
            {
                "........",
                ".KKKK...",
                "KKKKKWWW",
                "KKKKKWWW",
                "KKKKKWWW",
                "KKKKKWWW",
                ".KKKK...",
                "........",
            },
            Core = new[]
            {
                new[]
                {
                    ".LL...LL.",
                    "LLLL.LLLL",
                    ".LLLRLLL.",
                    "...RGR...",
                },
                new[]
                {
                    ".LL...LL.",
                    "LLLL.LLLL",
                    ".LLGRRLL.",
                    "...RRG...",
                },
            },
        },
        new Costume
        {
            Id = "silvester", Title = "Silvester", Tips = "GRBL",
            Colors = new Dictionary<char, int>
            {
                { 'N', 0x161b3d }, { 'G', 0xf2c230 }, { 'Y', 0xffe27a }, { 'W', 0xffffff }, { 'R', 0xf2545b }, { 'B', 0x7aa7f0 }, { 'L', 0x5cc26a }, { 'P', 0xe07bd8 }, { 'M', 0x2b3366 }, { 'A', 0xb9c0c9 },
            },
            Eye = 'W', Limb = 'M',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNRNNNNNNNNNNNNNNNPNNNNNNNNNNNG",
                "GNNNNNNNNNNNLNNNNNNNNNNNNNNBNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNRNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNYNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNLNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNBNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
                "GNNNNNNNNGGGNGGGNGGGNGGGNNNNNNNG",
                "GNNNNLNNNNNGNGNGNNNGNNNGNNNNNNNG",
                "GNNNNNNNNGGGNGNGNGGGNNGNNNPNNNNG",
                "GNNNNNNNNGNNNGNGNGNNNNGNNNNNNNNG",
                "GNNNNNNNNGGGNGGGNGGGNNGNNNNNNNNG",
                "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
            },
            Lens = new[]
            {
                "....GG....",
                "...GYYG...",
                "GGGY..YGGG",
                "GY......YG",
                ".GY....YG.",
                "..G....G..",
                ".GY....YG.",
                "GY.GGGG.YG",
                "GGG....GGG",
                "..........",
            },
            Leg = new[]
            {
                "MMMM",
                "MMMM",
                "MMMM",
                "GGGG",
                "1111",
                "1111",
            },
            Hand = new[]
            {
                "Y.W.Y...",
                ".YWY....",
                "WWYWW...",
                ".YWYA...",
                "Y.W.AA..",
                ".....AA.",
                "......AA",
                ".......A",
            },
            Core = new[]
            {
                new[]
                {
                    "....P....",
                    ".P..P..P.",
                    "..P.Y.P..",
                    "...YYY...",
                    "PPYYWYYPP",
                    "...YYY...",
                    "..P.Y.P..",
                    ".P..P..P.",
                    "....P....",
                },
                new[]
                {
                    "...Y.Y...",
                    "Y..Y.Y..Y",
                    "..YYPYY..",
                    "YY.PWP.YY",
                    "..YPWPY..",
                    "YY.PWP.YY",
                    "..YYPYY..",
                    "Y..Y.Y..Y",
                    "...Y.Y...",
                },
            },
        },
        new Costume
        {
            Id = "pirat", Title = "Pirat", Tips = "TTPT",
            Colors = new Dictionary<char, int>
            {
                { 'S', 0xd97757 }, { 'K', 0x15151a }, { 'G', 0xd8b54a }, { 'W', 0xffffff }, { 'R', 0xc8323c }, { 'A', 0xc3cad3 }, { 'T', 0x6b3f1f }, { 'P', 0xc99a5b },
            },
            Eye = 'K', Limb = 'S',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
                "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
                "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
                "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
                "KGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
                "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
                "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
                "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
                "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
                "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
                "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
                "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
            },
            Lens = new[]
            {
                "..",
            },
            Leg = new[]
            {
                "KKKK",
                "KKKK",
                "KKKK",
                "1111",
                "1111",
                "1111",
            },
            Hand = new[]
            {
                "..AAA...",
                ".A...A..",
                ".A......",
                ".A...TTT",
                "..AAATTT",
                ".....TTT",
                "........",
                "........",
            },
            Core = new[]
            {
                new[]
                {
                    "W.WWW.W",
                    ".WWWWW.",
                    ".W.W.W.",
                    "..WWW..",
                },
                new[]
                {
                    "W.WWW.W",
                    ".WWWWW.",
                    ".WW.WW.",
                    "..WWW..",
                },
            },
        },
        new Costume
        {
            Id = "astronaut", Title = "Astronaut", Tips = "AAAA",
            Colors = new Dictionary<char, int>
            {
                { 'W', 0xf4f6fa }, { 'A', 0xc3cad6 }, { 'D', 0x6f7889 }, { 'V', 0x1b2a55 }, { 'H', 0x4f6fc2 }, { 'R', 0xf2545b }, { 'Y', 0xffc83d }, { 'L', 0x5cc26a }, { 'B', 0x7aa7f0 },
            },
            Eye = 'W', Limb = 'W',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
                "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
                "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
                "AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA",
                "AWVVHHVVVVVVVVVVVVVVVVVVVVVVVVWA",
                "AVVHHVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AVHHVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AVHVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
                "AWVVVVVVVVVVVVVVVVVVVVVVVVVVVVWA",
                "AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA",
                "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
                "AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA",
                "AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA",
                "AWABBBAWWWDARAAYAALAADWWWWWWWWWA",
                "AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA",
                "AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA",
                "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
            },
            Lens = new[]
            {
                "..",
            },
            Leg = new[]
            {
                "WWWW",
                "WWWW",
                "AAAA",
                "DDDD",
                "1111",
                "1111",
            },
            Hand = new[]
            {
                "........",
                ".WWWW...",
                "WWWWWAAA",
                "WWWWWAAA",
                "WWWWWAAA",
                "WWWWWAAA",
                ".WWWW...",
                "........",
            },
            Core = new[]
            {
                new[]
                {
                    "..R..",
                    ".RRR.",
                    "..D..",
                    "..D..",
                },
                new[]
                {
                    "..D..",
                    ".DDD.",
                    "..D..",
                    "..D..",
                },
            },
        },
        new Costume
        {
            Id = "detektiv", Title = "Detektiv", Tips = "DDDD",
            Colors = new Dictionary<char, int>
            {
                { 'C', 0xc9a46a }, { 'T', 0x9c7a45 }, { 'B', 0x8a6238 }, { 'D', 0x3d2a18 }, { 'K', 0x15151a }, { 'G', 0xe0be52 }, { 'L', 0xbfe3f5 }, { 'S', 0xd97757 }, { 'W', 0xffffff }, { 'Y', 0xfff2b0 },
            },
            Eye = 'K', Limb = 'C',
            CoreY = 0, LensY = 4,
            Body = new[]
            {
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
                "DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD",
                "DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD",
                "DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD",
                "DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD",
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
                "DCCCCCCCCCCCCTTTTTTCCCCCCCCCCCCD",
                "DTCCCCCCCCCCCCTTTTCCCCCCCCCCCCTD",
                "DCTCCCCCCKCCCCCTTCCCCCKCCCCCCTCD",
                "DCCTCCCCCCCCCCCTTCCCCCCCCCCCTCCD",
                "DCCCTCCCCKCCCCCTTCCCCCKCCCCTCCCD",
                "DCCCCTCCCCCCCCCTTCCCCCCCCCTCCCCD",
                "DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD",
                "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
            },
            Lens = new[]
            {
                "..",
            },
            Leg = new[]
            {
                "KKKK",
                "KKKK",
                "KKKK",
                "KKKK",
                "1111",
                "1111",
            },
            Hand = new[]
            {
                ".GGGG...",
                "GLLLLG..",
                "GLWLLG..",
                "GLLLLG..",
                ".GGGGD..",
                ".....DD.",
                "......DD",
                ".......D",
            },
            Core = new[]
            {
                new[]
                {
                    ".GGG.",
                    "G...G",
                    "...G.",
                    "..G..",
                    ".....",
                    "..G..",
                },
                new[]
                {
                    ".YYY.",
                    "Y...Y",
                    "...Y.",
                    "..Y..",
                    ".....",
                    "..Y..",
                },
            },
        },
    };

    static readonly Costume[] every = old.Concat(NewCostumes.All).ToArray();

    /// <summary>
    /// Costumes that come one after another, see Feature.HasCome.
    /// Nothing has to be loaded for them.
    /// </summary>
    static readonly Dictionary<string, DateTime> Opens = new Dictionary<string, DateTime>
    {
        { "boxer", new DateTime(2026, 12, 22, 17, 0, 0) },
        { "weihnachten", new DateTime(2026, 12, 24, 9, 0, 0) },
        { "pirat", new DateTime(2026, 12, 30, 17, 0, 0) },
        { "silvester", new DateTime(2027, 1, 1, 0, 0, 0) },
        { "astronaut", new DateTime(2027, 1, 5, 17, 0, 0) },
        { "detektiv", new DateTime(2027, 1, 9, 17, 0, 0) },
        { "amor", new DateTime(2027, 2, 14, 17, 0, 0) },
        { "flummi", new DateTime(2027, 2, 15, 17, 0, 0) },
        { "turboflummi", new DateTime(2027, 2, 15, 17, 0, 0) },
        { "komet", new DateTime(2027, 2, 16, 17, 0, 0) },
        { "raeuber", new DateTime(2027, 2, 17, 17, 0, 0) },
        { "schatten", new DateTime(2027, 2, 26, 17, 0, 0) },
        { "schleife", new DateTime(2027, 3, 5, 17, 0, 0) },
        { "nachteule", new DateTime(2027, 3, 12, 17, 0, 0) },
        { "gecko", new DateTime(2027, 3, 19, 17, 0, 0) },
        { "hase", new DateTime(2027, 3, 26, 17, 0, 0) },
        { "einauge", new DateTime(2027, 4, 2, 17, 0, 0) },
        { "koch", new DateTime(2027, 4, 9, 17, 0, 0) },
        { "gaertner", new DateTime(2027, 4, 16, 17, 0, 0) },
        { "drache", new DateTime(2027, 4, 23, 17, 0, 0) },
        { "ritter", new DateTime(2027, 4, 30, 17, 0, 0) },
        { "biene", new DateTime(2027, 5, 7, 17, 0, 0) },
        { "roboter", new DateTime(2027, 5, 14, 17, 0, 0) },
        { "zauberer", new DateTime(2027, 5, 21, 17, 0, 0) },
        { "feuerwehr", new DateTime(2027, 5, 28, 17, 0, 0) },
        { "kaktus", new DateTime(2027, 6, 4, 17, 0, 0) },
        { "alien", new DateTime(2027, 6, 11, 17, 0, 0) },
        { "taucher", new DateTime(2027, 6, 18, 17, 0, 0) },
        { "eis", new DateTime(2027, 6, 25, 17, 0, 0) },
        { "hai", new DateTime(2027, 7, 2, 17, 0, 0) },
        { "kuerbis", new DateTime(2027, 10, 15, 17, 0, 0) },
        { "geist", new DateTime(2027, 10, 22, 17, 0, 0) },
        { "pinguin", new DateTime(2027, 12, 3, 17, 0, 0) },
    };

    /// <summary>The local time it comes, or the beginning of time for one that was always there.</summary>
    public DateTime Opening { get { DateTime at; return Opens.TryGetValue(Id, out at) ? at : Paint != null ? Feature.Play.Opening : DateTime.MinValue; } }
    public bool IsOpen(DateTime now) { return Feature.HasCome(Opening, now); }
    /// <summary>In the order they come.</summary>
    public static IEnumerable<Costume> InTurn { get { return All.OrderBy(one => one.Opening); } }

    public static Costume Named(string id) { return All.Concat(Paints).FirstOrDefault(one => one.Id == id) ?? Original; }

    static string[] Mirror(string[] rows) { return rows.Select(row => new string(row.Reverse().ToArray())).ToArray(); }

    static string[] Raised(string[] rows)
    {
        return rows.Select((_, y) => new string(rows.Select((__, x) => rows[rows.Length - 1 - x][y]).ToArray())).ToArray();
    }

    static bool IsLeg(Block one) { return one.Color == Scene.Skin && one.W == 4; }

    void Fill(List<Block> to, int x, int y, int w, int h, char color) { to.Add(new Block(x, y, w, h, Colors[color])); }

    void Put(List<Block> to, string[] rows, int x, int y, char tip = '.')
    {
        // A run that stood in the row above too only grows, to draw less.
        var above = new Dictionary<string, int>();
        for (var j = 0; j < rows.Length; j++)
        {
            var here = new Dictionary<string, int>();
            var row = rows[j];
            for (int i = 0, end = 0; i < row.Length; i = end)
            {
                while (end < row.Length && row[end] == row[i]) end++;
                var color = row[i] == '1' ? tip : row[i];
                if (color == '.') continue;
                var key = i + " " + end + " " + color;
                int at;
                if (above.TryGetValue(key, out at))
                    to[at] = new Block(to[at].X, to[at].Y, to[at].W, to[at].H + 1, to[at].Color);
                else
                {
                    at = to.Count;
                    Fill(to, x + i, y + j, end - i, 1, color);
                }
                here[key] = at;
            }
            above = here;
        }
    }

    static List<Block> Coat(List<Block> all, int main, Shades paint, int tick)
    {
        var to = new List<Block>();
        for (var n = 0; n < all.Count; n++)
        {
            var at = all[n];
            if (at.Color != Scene.Skin) { to.Add(at); continue; }
            to.Add(new Block(at.X, at.Y, at.W, at.H, n != main && paint.Glint != null ? paint.Dark : paint.Base));
            if (n != main) continue;
            to.Add(new Block(at.X, at.Y, at.W, 2, paint.Light));
            to.Add(new Block(at.X, at.Y + at.H - 3, at.W, 3, paint.Dark));
            var x = at.X + tick % 30 * 3;
            if (paint.Glint != null && x + 3 <= at.X + at.W) to.Add(new Block(x, at.Y, 3, at.H, paint.Glint.Value));
        }
        return to;
    }

    /// <summary>The line of his clothes for line `y` of a body this large. Wider than them, he stretches them.</summary>
    string RowOf(Block one, int y)
    {
        var line = Body[y == one.H - 1 ? 19 : one.H > 20 ? y * 20 / one.H : Math.Min(y, 18)];
        var row = one.W <= line.Length ? line : new string(Enumerable.Range(0, one.W).Select(x => line[x * line.Length / one.W]).ToArray());
        return row.Substring(0, one.W - 1) + row[row.Length - 1];
    }

    /// <summary>The scene's rectangles dressed, on a grid twice as fine.</summary>
    public List<Block> Dress(IEnumerable<Block> scene, int tick, Mood? mood = null)
    {
        Prop prop = null;
        if (Props != null && mood != null) Props.TryGetValue(mood.Value, out prop);
        var all = scene.Where(one => prop == null || !prop.IsInstead || one.Color == Scene.Skin || one.Color == Scene.Dark).Select(one => new Block(one.X * 2, one.Y * 2, one.W * 2, one.H * 2, one.Color)).ToList();
        var main = all.FindIndex(one => one.Color == Scene.Skin && one.W >= 30);
        if (Paint != null) return Coat(all, main, Paint, tick);
        if (Body == null || main < 0) return all;

        var body = all[main];
        var to = new List<Block>();
        var legs = all.Where(IsLeg).ToList();
        Func<Block, bool> isEye = one => one.Color == Scene.Dark && one.Y >= body.Y;
        if (Edge != '.')
            foreach (var one in legs) Fill(to, one.X - 1, one.Y, one.W + 2, one.H, Edge);
        for (var i = 0; Bar != '.' && i < 4 && i + 1 < legs.Count; i += 2)
        {
            int w = legs[i + 1].X + 8 - legs[i].X, under = body.Y + body.H;
            if (Edge != '.') Fill(to, legs[i].X - 3, under, w + 2, 3, Edge);
            Fill(to, legs[i].X - 2, under, w, 2, Bar);
        }

        var leg = 0;
        for (var n = 0; n < all.Count; n++)
        {
            var one = all[n];
            if (n == main)
            {
                Fill(to, one.X, one.Y, one.W, one.H, Limb);
                // However much of him shows, his outline stays closed.
                Put(to, Enumerable.Range(0, one.H).Select(y => RowOf(one, y)).ToArray(), one.X, one.Y);
                var middle = one.X + one.W / 2;
                var left = all.Where(isEye).Where(eye => eye.X + eye.W / 2 < middle).ToList();
                var right = all.Where(isEye).Where(eye => eye.X + eye.W / 2 >= middle).ToList();
                Action<string[], int, int> center = (rows, sum, y) => Put(to, rows, sum / 2 - rows[0].Length / 2, one.Y + y);
                center(Core[tick / 4 % 2], left.Select(eye => eye.X + eye.W).DefaultIfEmpty(middle).Max() + right.Select(eye => eye.X).DefaultIfEmpty(middle).Min(), CoreY);
                foreach (var eyes in new[] { left, right })
                    center(Lens, eyes.Select(eye => eye.X).DefaultIfEmpty(middle).Min() + eyes.Select(eye => eye.X + eye.W).DefaultIfEmpty(middle).Max(), LensY);
            }
            else if (IsLeg(one))
            {
                Fill(to, one.X, one.Y, one.W, one.H, Limb);
                var rows = Leg.Skip(6 - Math.Min(one.H, 6)).ToArray();
                Put(to, rows, one.X, one.Y + one.H - rows.Length, Tips[leg++ % 4]);
            }
            else if (one.Color == Scene.Skin)
            {
                var isLeft = one.X + one.W / 2 < body.X + body.W / 2;
                var isRaised = one.H >= 10 && one.Y <= body.Y;
                var reach = isRaised ? 4 : 7;
                var hand = isRaised ? Raised(Hand) : prop != null && prop.Hand != null ? prop.Hand : Hand;
                Put(to, isLeft ? hand : Mirror(hand), isLeft ? body.X - reach : body.X + body.W + reach - 8,
                    isRaised ? one.Y - 2 : one.Y + one.H / 2 - 4);
            }
            else if (isEye(one)) Fill(to, one.X, one.Y, one.W, one.H, Eye);
            else to.Add(one);
        }
        if (prop != null)
        {
            // It moves with him; nothing of it goes over the top or under the ground.
            var top = Math.Max(0, body.Y + prop.Y);
            Put(to, prop.Rows.Skip(top - body.Y - prop.Y).Take(44 - top).ToArray(), body.X + prop.X, top);
        }
        return to;
    }
}
