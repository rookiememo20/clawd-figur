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

    public static readonly Costume Original = new Costume { Id = "original", Title = "Original" };

    public static readonly Costume[] All =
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
    };

    public static Costume Named(string id) { return All.FirstOrDefault(one => one.Id == id) ?? Original; }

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

    /// <summary>The scene's rectangles dressed, on a grid twice as fine.</summary>
    public List<Block> Dress(IEnumerable<Block> scene, int tick)
    {
        var all = scene.Select(one => new Block(one.X * 2, one.Y * 2, one.W * 2, one.H * 2, one.Color)).ToList();
        var main = all.FindIndex(one => one.Color == Scene.Skin && one.W >= 30);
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
                Put(to, Enumerable.Range(0, one.H).Select(y => Body[y == one.H - 1 ? 19 : Math.Min(y, 18)])
                    .Select(row => row.Substring(0, one.W - 1) + row[row.Length - 1]).ToArray(), one.X, one.Y);
                var middle = one.X + one.W / 2;
                var left = all.Where(isEye).Where(eye => eye.X + eye.W / 2 < middle).ToList();
                var right = all.Where(isEye).Where(eye => eye.X + eye.W / 2 >= middle).ToList();
                Action<string[], int, int> center = (rows, sum, y) => Put(to, rows, sum / 2 - rows[0].Length / 2, one.Y + y);
                center(Core[tick / 4 % 2], left.Max(eye => eye.X + eye.W) + right.Min(eye => eye.X), CoreY);
                foreach (var eyes in new[] { left, right })
                    center(Lens, eyes.Min(eye => eye.X) + eyes.Max(eye => eye.X + eye.W), LensY);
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
                var hand = isRaised ? Raised(Hand) : Hand;
                Put(to, isLeft ? hand : Mirror(hand), isLeft ? body.X - reach : body.X + body.W + reach - 8,
                    isRaised ? one.Y - 2 : one.Y + one.H / 2 - 4);
            }
            else if (isEye(one)) Fill(to, one.X, one.Y, one.W, one.H, Eye);
            else to.Add(one);
        }
        return to;
    }
}
