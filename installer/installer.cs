// FFBot ACT installer. Compiled by build.mjs with the C# compiler that ships with Windows (C# 5: no $"", no ?.).
// Silent use: FFBot-ACT-Setup.exe /install "C:\FFBot"   or   /uninstall "C:\FFBot"   (exit code 0 = done)
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;
using Timer = System.Windows.Forms.Timer;

[assembly: AssemblyTitle("FFBot ACT Setup")]
[assembly: AssemblyProduct("FFBot ACT")]
[assembly: AssemblyCompany("BakaBaoTV")]
[assembly: AssemblyDescription("Damage meter overlay for FFBot, a game by Elbody")]
[assembly: AssemblyVersion("1.2.0.0")]

public static class Mod
{
    public const string Folder = "ffbot_act", Page = "ffbot-act.html";
    static readonly Regex Block = new Regex(@"\r?\n?; >>> FFBot ACT.*?; <<< FFBot ACT[^\n]*\n?", RegexOptions.Singleline);
    static readonly UTF8Encoding Utf8 = new UTF8Encoding(false); // Godot reads UTF-8, without a byte order mark

    static Stream Res(string name) { return Assembly.GetExecutingAssembly().GetManifestResourceStream(name); }
    public static string PagePath(string dir) { return Path.Combine(dir, Folder, Page); }
    public static bool IsGame(string dir) { return dir != "" && File.Exists(Path.Combine(dir, "FFBot.exe")) && File.Exists(Path.Combine(dir, "FFBot.pck")); }
    // The streamer's own look: an update never replaces it, and an uninstall keeps it if it was changed
    static bool IsYours(string file) { return file == Theme.File || file == "custom.css"; }
    public static string Text(ZipArchiveEntry e) { using (var r = new StreamReader(e.Open())) return r.ReadToEnd(); }
    // The package: the same zip as the manual download. The one inside this tool, or a newer one from GitHub after Download()
    public static ZipArchive Payload() { return new ZipArchive(fresh != null ? new MemoryStream(fresh) : Res("payload.zip"), ZipArchiveMode.Read); }
    public static Dictionary<string, ZipArchiveEntry> Files(ZipArchive zip)
    {
        var l = new Dictionary<string, ZipArchiveEntry>();
        foreach (ZipArchiveEntry e in zip.Entries) if (e.Name != "" && e.FullName.StartsWith(Folder + "/")) l[e.FullName.Substring(Folder.Length + 1)] = e;
        return l;
    }
    static string In(string root, string name) // never outside of the folder, whatever the zip says
    {
        root = Path.GetFullPath(root).TrimEnd('\\') + "\\"; string p = Path.GetFullPath(Path.Combine(root, name.Replace('/', '\\')));
        if (!p.StartsWith(root, StringComparison.OrdinalIgnoreCase)) throw new Exception("Unexpected file name: " + name);
        return p;
    }

    // Updates. download/version.txt on GitHub is one line: version of the meter, version of this tool, SHA-256 of the meter's zip.
    // The tool only reads these two files, and only replaces the meter when the streamer clicks the button
    public static string Source = "https://raw.githubusercontent.com/BakaBao/ffbot-act/main/download/"; // the tests use a local address
    public static string Online = "", OnlineTool = ""; static string sum = "", inside; static byte[] fresh;
    class Web : WebClient
    {
        protected override WebRequest GetWebRequest(Uri u) { WebRequest r = base.GetWebRequest(u); r.Timeout = 10000; var h = r as HttpWebRequest; if (h != null) { h.UserAgent = "ffbot-act"; h.ReadWriteTimeout = 20000; } return r; }
    }
    static byte[] Get(string file) { ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072; using (var w = new Web()) return w.DownloadData(Source + file); } // 3072: TLS 1.2
    public static void Check()
    {
        Match m = Regex.Match(Encoding.ASCII.GetString(Get("version.txt")), @"^(\d{1,3}\.\d{1,3}) (\d{1,3}\.\d{1,3}) ([0-9a-f]{64})\s*$");
        if (m.Success) { sum = m.Groups[3].Value; OnlineTool = m.Groups[2].Value; Online = m.Groups[1].Value; }
    }
    public static void Download()
    {
        byte[] b = Get("FFBot-ACT-" + Online + "-manual.zip"); string h;
        using (var s = SHA256.Create()) h = BitConverter.ToString(s.ComputeHash(b)).Replace("-", "").ToLowerInvariant();
        if (h != sum) throw new Exception("The downloaded file is not the expected one.");
        fresh = b;
    }
    public static bool Newer(string a, string b) { return a != "" && (b == "" || new Version(a) > new Version(b)); }
    static string VersionOf(string page) { return Regex.Match(page.Substring(0, Math.Min(400, page.Length)), @"FFBot ACT (\d{1,3}\.\d{1,3})\b").Groups[1].Value; }
    static string Packed() { using (var zip = Payload()) return VersionOf(Text(Files(zip)[Page])); }
    public static string Installed(string dir) { return File.Exists(PagePath(dir)) ? VersionOf(File.ReadAllText(PagePath(dir))) : ""; }
    public static string Latest { get { if (inside == null) inside = Packed(); return Newer(Online, inside) ? Online : inside; } }
    public static bool MustDownload { get { return fresh == null && Latest != inside; } }

    public static bool IsInstalled(string dir)
    {
        string cfg = Path.Combine(dir, "override.cfg");
        return File.Exists(PagePath(dir)) && File.Exists(cfg) && Block.IsMatch(File.ReadAllText(cfg));
    }
    // The mod rewrites this file twice a second while FFBot is on the battle screen
    public static bool IsRunning(string dir)
    {
        string f = Path.Combine(dir, Folder, "live", "battlelog.json");
        return File.Exists(f) && (DateTime.UtcNow - File.GetLastWriteTimeUtc(f)).TotalSeconds < 10;
    }
    public static bool GameOpen(string dir)
    {
        string exe = Path.GetFullPath(Path.Combine(dir, "FFBot.exe"));
        foreach (string p in OpenGames()) if (string.Equals(p, exe, StringComparison.OrdinalIgnoreCase)) return true;
        return false;
    }
    public static List<string> OpenGames()
    {
        var l = new List<string>();
        foreach (Process p in Process.GetProcessesByName("FFBot")) try { l.Add(p.MainModule.FileName); } catch { }
        return l;
    }

    public static void Install(string dir)
    {
        if (!IsGame(dir)) throw new Exception("FFBot.exe / FFBot.pck not found in: " + dir);
        dir = Path.GetFullPath(dir);
        if (Newer(Installed(dir), Packed())) throw new Exception("A newer version is already installed: " + Installed(dir));
        string root = Path.Combine(dir, Folder), block;
        using (var zip = Payload())
        {
            Dictionary<string, ZipArchiveEntry> l = Files(zip);
            foreach (string f in l.Keys) In(root, f); // all the names are checked before the first file is written
            using (var r = new StreamReader(zip.GetEntry("override.cfg").Open())) block = r.ReadToEnd().Replace("\r\n", "\n").TrimEnd('\n') + "\n";
            foreach (var f in l)
            {
                string to = In(root, f.Key);
                if (IsYours(f.Key) && File.Exists(to)) continue;
                Directory.CreateDirectory(Path.GetDirectoryName(to));
                f.Value.ExtractToFile(to, true);
            }
            // What Uninstall() will remove, even if this tool is older than the installed version
            var names = new SortedSet<string>(l.Keys); names.UnionWith(Listed(root)); names.Add(List);
            File.WriteAllLines(Path.Combine(root, List), names);
        }
        string cfg = Path.Combine(dir, "override.cfg"), old = File.Exists(cfg) ? File.ReadAllText(cfg) : "", keep = Path.Combine(dir, "override.before-ffbot-act.cfg");
        if (old != "" && !Block.IsMatch(old) && !File.Exists(keep)) File.Copy(cfg, keep);
        // The relative path only works when FFBot starts from its own folder: the absolute one covers shortcuts and launchers
        string abs = dir.Replace('\\', '/').TrimEnd('/') + "/";
        block = Regex.Replace(block, "^(FFBotAct\\w+)=\"\\*res://(.+)\"$", delegate(Match m) { return m.Value + "\n" + m.Groups[1].Value + "Abs=\"*" + abs + m.Groups[2].Value + "\""; }, RegexOptions.Multiline);
        old = Block.Replace(old, "");
        if (old != "" && !old.EndsWith("\n")) old += "\n";
        File.WriteAllText(cfg, old + (old == "" ? "" : "\n") + block, Utf8);
    }

    const string List = "files.txt";
    static string[] Listed(string root) { string f = Path.Combine(root, List); return File.Exists(f) ? File.ReadAllLines(f) : new string[0]; }

    // Removes only what Install() and the mod wrote: anything else in the folder stays, and so does a customized look
    public static void Uninstall(string dir)
    {
        string cfg = Path.Combine(dir, "override.cfg"), root = Path.Combine(dir, Folder);
        if (File.Exists(cfg))
        {
            string old = File.ReadAllText(cfg), rest = Block.Replace(old, "");
            if (rest.Trim() == "") File.Delete(cfg); else if (rest != old) File.WriteAllText(cfg, rest, Utf8);
        }
        if (!Directory.Exists(root)) return;
        var files = new HashSet<string>(Listed(root));
        using (var zip = Payload()) foreach (var f in Files(zip))
            {
                string mine = Path.Combine(root, f.Key);
                if (IsYours(f.Key) && File.Exists(mine) && File.ReadAllText(mine) != Text(f.Value)) files.Remove(f.Key); else files.Add(f.Key);
            }
        foreach (string f in new[] { "battlelog.json", "battlelog.json.tmp", "state.json", "state.json.tmp", "battles.log", "battles.old.log" }) files.Add("live/" + f);
        foreach (string f in files) { string p = In(root, f); if (File.Exists(p)) File.Delete(p); }
        foreach (string d in Directory.GetDirectories(root)) if (Directory.GetFileSystemEntries(d).Length == 0) Directory.Delete(d);
        if (Directory.GetFileSystemEntries(root).Length == 0) Directory.Delete(root);
    }
}

// The look of the meter: one line of CSS variables in theme.css, read again by the overlay every 2 seconds
public class Theme
{
    public const string File = "theme.css";
    public Color Bg, Text, Accent, Dps, Tank, Heal;
    public int Alpha, Bar, Radius, Cols; public bool Frame; public string Font; // Cols: 1 or 2 columns, 3 compact with the legend
    public static readonly double[] Fill = { .42, .85, .18 }; public static readonly int[] Strip = { 4, 0, 6 }; // Bar: 0 tinted, 1 solid, 2 thin
    public string Size { get { return Cols == 1 ? "320 × 560" : Cols == 2 ? "640 × 287" : "424 × 364"; } }

    static string Hex(Color c) { return "#" + (c.ToArgb() & 0xFFFFFF).ToString("X6"); }
    static string Rgba(Color c, int pct) { return "rgba(" + c.R + "," + c.G + "," + c.B + "," + (pct >= 100 ? "1" : "." + pct.ToString("00")) + ")"; }
    public static bool IsLight(Color c) { return .299 * c.R + .587 * c.G + .114 * c.B > 140; }
    public string Css()
    {
        bool w = IsLight(Text);
        return ":root{--bg:" + Rgba(Bg, Alpha) + ";--text:" + Hex(Text) + ";--dim:" + Rgba(Text, 70) + ";--row:" + Rgba(Text, 9) + ";--accent:" + Hex(Accent) + ";--dps:" + Hex(Dps) + ";--tank:" + Hex(Tank) + ";--heal:" + Hex(Heal)
            + ";--fill:" + Fill[Bar].ToString(CultureInfo.InvariantCulture) + ";--strip:" + Strip[Bar] + "px;--radius:" + Radius + "px;--frame:" + (Frame ? Hex(Accent) : "transparent")
            + ";--shadow:" + (!w ? "none" : Alpha < 40 ? "0 0 3px #000,0 1px 2px #000" : "0 1px 2px rgba(0,0,0,.9)") + ";--good:" + (!w ? "#0B6B34" : Bar == 1 ? "#DDFFE3" : "#A9E6B2") + ";--bad:" + (w ? "#FFB3B3" : "#A31621") + ";--font:'" + Font + "','Segoe UI',sans-serif;--cols:" + Cols + "}";
    }
    // Reads a theme file, even one edited by hand: a missing or unreadable value keeps the one of "or"
    public static Theme Parse(string css, Theme or)
    {
        var v = new Dictionary<string, string>();
        foreach (Match m in Regex.Matches(css, @"--(\w+)\s*:\s*([^;}]+)")) v[m.Groups[1].Value] = m.Groups[2].Value.Trim();
        Func<string, string> get = delegate(string k) { string s; return v.TryGetValue(k, out s) ? s : ""; };
        Func<string, Color, Color> col = delegate(string k, Color d) { return Regex.IsMatch(get(k), "^#[0-9A-Fa-f]{6}$") ? Color.FromArgb(255, Color.FromArgb(Convert.ToInt32(get(k).Substring(1), 16))) : d; };
        Func<string, int, int, int, int> num = delegate(string k, int d, int min, int max) { int n; return int.TryParse(get(k).Replace("px", ""), out n) ? Math.Max(min, Math.Min(max, n)) : d; };
        Theme t = or == null ? new Theme { Bg = Color.Black, Text = Color.White, Accent = Color.White, Dps = Color.Red, Tank = Color.Blue, Heal = Color.Green, Alpha = 90, Cols = 1, Font = "Segoe UI" } : (Theme)or.MemberwiseClone();
        Match b = Regex.Match(get("bg"), @"^rgba\((\d{1,3}),(\d{1,3}),(\d{1,3}),([\d.]+)\)$"); double a;
        if (b.Success && double.TryParse(b.Groups[4].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out a))
        {
            t.Bg = Color.FromArgb(Math.Min(255, int.Parse(b.Groups[1].Value)), Math.Min(255, int.Parse(b.Groups[2].Value)), Math.Min(255, int.Parse(b.Groups[3].Value)));
            t.Alpha = (int)Math.Round(Math.Max(0, Math.Min(1, a)) * 100);
        }
        t.Text = col("text", t.Text); t.Accent = col("accent", t.Accent); t.Dps = col("dps", t.Dps); t.Tank = col("tank", t.Tank); t.Heal = col("heal", t.Heal);
        int strip = Array.IndexOf(Strip, num("strip", -1, 0, 99)); if (strip >= 0) t.Bar = strip;
        t.Radius = num("radius", t.Radius, 0, 14); t.Cols = num("cols", t.Cols, 1, 3);
        if (get("frame") != "") t.Frame = get("frame") != "transparent";
        Match f = Regex.Match(get("font"), "^['\"]([^'\"\\\\<>]+)['\"]"); if (f.Success) t.Font = f.Groups[1].Value;
        return t;
    }
    // The ready-made themes, in the package's themes folder. The first one is the default look
    public static List<KeyValuePair<string, Theme>> Presets()
    {
        var l = new List<KeyValuePair<string, Theme>>();
        using (var zip = Mod.Payload()) foreach (var f in Mod.Files(zip))
                if (f.Key.StartsWith("themes/")) l.Add(new KeyValuePair<string, Theme>(Path.GetFileNameWithoutExtension(f.Key), Parse(Mod.Text(f.Value), null)));
        l.Sort(delegate(KeyValuePair<string, Theme> a, KeyValuePair<string, Theme> b) { return a.Key == b.Key ? 0 : a.Key == "Slate" ? -1 : b.Key == "Slate" ? 1 : string.CompareOrdinal(a.Key, b.Key); });
        return l;
    }
    public static string PathIn(string dir) { return Path.Combine(dir, Mod.Folder, File); }
    public static Theme Read(string dir) { Theme d = Presets()[0].Value; string f = PathIn(dir); return System.IO.File.Exists(f) ? Parse(System.IO.File.ReadAllText(f), d) : d; }
    public void Save(string dir) { System.IO.File.WriteAllText(PathIn(dir), "/* FFBot ACT look, written by \"Look and colors\" in the installer. Your own CSS rules go in custom.css. */\n" + Css() + "\n"); }
}

public class LookForm : AppForm
{
    readonly string dir; Theme t; bool filling;
    readonly List<KeyValuePair<string, Theme>> presets = Theme.Presets();
    readonly ComboBox theme = new ComboBox(), font = new ComboBox(), bar = new ComboBox(), cols = new ComboBox();
    readonly TrackBar alpha = new TrackBar(), radius = new TrackBar(); readonly CheckBox frame = new CheckBox();
    readonly List<Action> swatches = new List<Action>();
    readonly PictureBox view = new PictureBox(); readonly Label size;
    readonly Bitmap heroes = new Bitmap(Assembly.GetExecutingAssembly().GetManifestResourceStream("sprites.png"));

    void Pick(ComboBox c, string label, int y, object[] items, Action changed)
    {
        Say(label, 24, y + 4, 120, 22, 9.5f, Dim, false);
        c.Left = 150; c.Top = y; c.Width = 200; c.DropDownStyle = ComboBoxStyle.DropDownList; c.FlatStyle = FlatStyle.Flat; c.BackColor = Panel; c.ForeColor = Paper; c.Font = new Font("Segoe UI", 9.5f); c.MaxDropDownItems = 20;
        c.Items.AddRange(items); c.SelectedIndexChanged += delegate { if (!filling) { changed(); Fill(); } }; Controls.Add(c);
    }
    void Slide(TrackBar b, string label, int y, int max, Action changed)
    {
        Say(label, 24, y + 4, 120, 22, 9.5f, Dim, false);
        b.AutoSize = false; b.Left = 143; b.Top = y; b.Width = 214; b.Height = 30; b.Maximum = max; b.TickStyle = TickStyle.None; b.LargeChange = Math.Max(1, max / 10); b.ValueChanged += delegate { if (!filling) { changed(); Fill(); } }; Controls.Add(b);
    }
    void Swatch(string label, int x, int y, Func<Color> get, Action<Color> set)
    {
        Button b = Btn("", x, y, 34, 26, false, delegate { using (var d = new ColorDialog { Color = get(), FullOpen = true }) if (d.ShowDialog(this) == DialogResult.OK) { set(Color.FromArgb(255, d.Color)); Fill(); } });
        b.AccessibleName = label; Say(label, x + 42, y + 4, 118, 20, 9.5f, Paper, false);
        swatches.Add(delegate { b.BackColor = b.FlatAppearance.MouseOverBackColor = get(); });
    }

    public LookForm(string gameDir)
    {
        dir = gameDir; t = Theme.Read(dir);
        Text = T("Look and colors", "Style et couleurs"); ClientSize = new Size(860, 560); StartPosition = FormStartPosition.CenterParent; MinimizeBox = false; ShowInTaskbar = false;
        var names = new List<object>(); foreach (var p in presets) names.Add(p.Key); names.Add(T("Custom", "Personnalisé"));
        var fonts = new List<object>(); foreach (FontFamily f in FontFamily.Families) if (f.IsStyleAvailable(FontStyle.Bold) && !Regex.IsMatch(f.Name, "['\"\\\\<>;{}]")) fonts.Add(f.Name);
        if (!fonts.Contains(t.Font)) fonts.Add(t.Font); foreach (var p in presets) if (!fonts.Contains(p.Value.Font)) fonts.Add(p.Value.Font);

        Pick(theme, T("Theme", "Thème"), 24, names.ToArray(), delegate { if (theme.SelectedIndex < presets.Count) t = Theme.Parse(presets[theme.SelectedIndex].Value.Css(), null); });
        Pick(cols, T("Layout", "Disposition"), 64, new object[] { T("One column", "Une colonne"), T("Two columns", "Deux colonnes"), T("Compact, with a legend", "Compacte, avec légende") }, delegate { t.Cols = cols.SelectedIndex + 1; });
        Pick(bar, T("Bars", "Barres"), 104, new object[] { T("Tinted", "Teintées"), T("Solid", "Pleines"), T("Color strip", "Liseré de couleur") }, delegate { t.Bar = bar.SelectedIndex; });
        Pick(font, T("Font", "Police"), 144, fonts.ToArray(), delegate { t.Font = (string)font.SelectedItem; });

        Say(T("Colors", "Couleurs"), 24, 192, 300, 22, 11f, Blue, true);
        Swatch(T("Background", "Fond"), 24, 222, delegate { return t.Bg; }, delegate(Color c) { t.Bg = c; });
        Swatch(T("Text", "Texte"), 24, 256, delegate { return t.Text; }, delegate(Color c) { t.Text = c; });
        Swatch(T("Accent", "Accent"), 24, 290, delegate { return t.Accent; }, delegate(Color c) { t.Accent = c; });
        Swatch(T("Damage dealers", "Attaquants"), 190, 222, delegate { return t.Dps; }, delegate(Color c) { t.Dps = c; });
        Swatch(T("Tanks", "Tanks"), 190, 256, delegate { return t.Tank; }, delegate(Color c) { t.Tank = c; });
        Swatch(T("Healers", "Soigneurs"), 190, 290, delegate { return t.Heal; }, delegate(Color c) { t.Heal = c; });

        Slide(alpha, T("Background opacity", "Opacité du fond"), 336, 100, delegate { t.Alpha = alpha.Value; });
        Slide(radius, T("Rounded corners", "Coins arrondis"), 372, 14, delegate { t.Radius = radius.Value; });
        frame.Text = T("Border around the meter", "Bordure autour du compteur"); frame.Left = 24; frame.Top = 410; frame.Width = 320; frame.Height = 26; frame.ForeColor = Paper; frame.Font = new Font("Segoe UI", 9.5f);
        frame.CheckedChanged += delegate { if (!filling) { t.Frame = frame.Checked; Fill(); } }; Controls.Add(frame);

        view.Left = 380; view.Top = 24; view.Width = 456; view.Height = 412; view.Paint += delegate(object o, PaintEventArgs e) { Draw(e.Graphics); }; Controls.Add(view);
        size = Say("", 380, 446, 456, 22, 9.5f, Paper, true);
        Say(T("Once saved, the meter in OBS follows within a few seconds.", "Une fois enregistré, le compteur suit dans OBS en quelques secondes."), 380, 468, 456, 36, 9.5f, Dim, false);

        AcceptButton = Btn(T("Save", "Enregistrer"), 24, 498, 160, 42, true, delegate
        {
            try { t.Save(dir); Close(); } catch (Exception x) { MessageBox.Show(this, x.Message, "FFBot ACT", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        });
        CancelButton = Btn(T("Cancel", "Annuler"), 196, 498, 110, 42, false, delegate { Close(); });
        Fill();
    }
    void Fill()
    {
        filling = true;
        int at = presets.FindIndex(delegate(KeyValuePair<string, Theme> p) { return p.Value.Css() == t.Css(); });
        theme.SelectedIndex = at < 0 ? presets.Count : at; cols.SelectedIndex = t.Cols - 1; bar.SelectedIndex = t.Bar; font.SelectedItem = t.Font; alpha.Value = t.Alpha; radius.Value = t.Radius; frame.Checked = t.Frame;
        foreach (Action a in swatches) a();
        size.Text = T("Size of the source in OBS: ", "Taille de la source dans OBS : ") + t.Size; view.Invalidate(); filling = false;
    }

    static GraphicsPath Round(RectangleF r, float d)
    {
        var p = new GraphicsPath(); if (d < 1) { p.AddRectangle(r); return p; }
        d *= 2; p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90); p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90); p.CloseFigure(); return p;
    }
    // A sketch of the overlay with six invented players, on a background that shows the transparency
    void Draw(Graphics g)
    {
        g.ScaleTransform(view.Width / 456f, view.Height / 412f); g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        for (int y = 0; y < 21; y++) for (int x = 0; x < 23; x++) using (var b = new SolidBrush((x + y) % 2 == 0 ? Color.FromArgb(104, 112, 122) : Color.FromArgb(88, 95, 104))) g.FillRectangle(b, x * 20, y * 20, 20, 20);
        bool mini = t.Cols == 3, one = t.Cols != 2; int w = mini ? 424 : one ? 320 : 640, top = mini ? 59 : one ? 74 : 44, step = mini ? 27 : 39, tall = step - 2, h = mini ? 364 : top + (one ? 6 : 3) * step + 6; float k = one ? 1f : 436f / 640;
        g.TranslateTransform((456 - w * k) / 2, (412 - h * k) / 2); g.ScaleTransform(k, k);
        using (GraphicsPath p = Round(new RectangleF(0, 0, w, h), t.Radius * 1.6f)) using (var b = new SolidBrush(Color.FromArgb(t.Alpha * 255 / 100, t.Bg))) using (var line = new Pen(t.Accent, 2)) { g.FillPath(b, p); if (t.Frame) g.DrawPath(line, p); }
        using (var big = new Font(t.Font, mini ? 16 : 19, FontStyle.Bold, GraphicsUnit.Pixel)) using (var small = new Font(t.Font, mini ? 13 : 15, FontStyle.Bold, GraphicsUnit.Pixel))
        {
            Write(g, "FF9  17", big, t.Accent, 12, 14, 0); Write(g, "0:56", big, t.Text, 108, 14, 0); Write(g, "480K dps", big, t.Text, w - 12, 14, 1);
            if (one) using (var line = new Pen(t.Accent, 2)) g.DrawLines(line, new[] { new PointF(12, top - 10), new PointF(56, top - 20), new PointF(98, top - 16), new PointF(140, top - 25), new PointF(186, top - 21), new PointF(230, top - 27), new PointF(w - 12, top - 23) });
            string[] n = { "Cactuar", "Moogle", "Tonberry", "Kupo", "Ultros", "Pupurun" }, v = { "136K  29%", "100K  21%", "70K  15%", "46K  10%", "25K  5%", "+36K" }; int[] role = { 0, 0, 1, 2, 0, 2 }; float[] part = { 1, .74f, .51f, .34f, .18f, .3f };
            for (int i = 0; i < 6; i++)
            {
                float x = one ? 12 : 12 + i / 3 * 312, y = top + (one ? i : i % 3) * step, rw = mini ? 280 : one ? 296 : 304; Color c = role[i] == 0 ? t.Dps : role[i] == 1 ? t.Tank : t.Heal;
                using (GraphicsPath p = Round(new RectangleF(x, y, rw, tall), t.Radius)) using (var row = new SolidBrush(Color.FromArgb(23, t.Text))) using (var fill = new SolidBrush(Color.FromArgb((int)(Theme.Fill[t.Bar] * 255), c))) using (var strip = new SolidBrush(c))
                {
                    g.FillPath(row, p); GraphicsState s = g.Save(); g.SetClip(p, CombineMode.Intersect); g.FillRectangle(fill, x, y, rw * part[i], tall); g.FillRectangle(strip, x, y, Theme.Strip[t.Bar], tall); g.Restore(s);
                }
                g.InterpolationMode = InterpolationMode.NearestNeighbor; g.DrawImage(heroes, new RectangleF(x + 3 + Theme.Strip[t.Bar], mini ? y : y + 2, 32, mini ? tall : 32), new RectangleF(i * 32, mini ? 2 : 0, 32, mini ? tall : 32), GraphicsUnit.Pixel);
                Write(g, n[i], big, t.Text, x + 40 + Theme.Strip[t.Bar], mini ? y + 3 : y + 8, 0); Write(g, v[i], small, t.Text, x + rw - 7, mini ? y + 5 : y + 10, 1);
            }
            if (mini)
            {
                string[] key = { "ROLE", "Damage", "Tank", "Healer", "TEAM DAMAGE", "Physical", "Magic", "Over time" }; Color[] dot = { t.Accent, t.Dps, t.Tank, t.Heal, t.Accent, Color.FromArgb(255, 159, 67), Color.FromArgb(156, 140, 255), Color.FromArgb(61, 220, 132) };
                for (int i = 0; i < key.Length; i++)
                {
                    bool title = i % 4 == 0; int y = top + i * 18 + i / 4 * 8;
                    if (!title) using (var b = new SolidBrush(dot[i])) g.FillRectangle(b, 302, i < 4 ? y + 2 : y + 6, 12, i < 4 ? 12 : 4);
                    Write(g, key[i], small, title ? t.Accent : t.Text, title ? 302 : 321, y, 0);
                }
            }
        }
    }
    static void Write(Graphics g, string s, Font f, Color c, float x, float y, int right)
    {
        using (var fmt = new StringFormat(StringFormat.GenericTypographic)) using (var b = new SolidBrush(c)) using (var dark = new SolidBrush(Color.FromArgb(200, 0, 0, 0)))
        {
            if (right == 1) fmt.Alignment = StringAlignment.Far;
            if (Theme.IsLight(c)) g.DrawString(s, f, dark, x, y + 1, fmt); g.DrawString(s, f, b, x, y, fmt);
        }
    }
}

// Colors and controls shared by the two windows
public class AppForm : Form
{
    static readonly bool Fr = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "fr";
    public static bool? Force; // language of the screenshots in the guide
    protected static string T(string en, string fr) { return (Force ?? Fr) ? fr : en; }
    protected static readonly Color Ink = Color.FromArgb(20, 25, 34), Panel = Color.FromArgb(36, 43, 56), Paper = Color.FromArgb(242, 245, 250), Dim = Color.FromArgb(166, 176, 192), Blue = Color.FromArgb(110, 205, 255), Strong = Color.FromArgb(38, 98, 196), Line = Color.FromArgb(70, 82, 102), Green = Color.FromArgb(111, 220, 140);
    protected AppForm()
    {
        AutoScaleDimensions = new SizeF(96, 96); AutoScaleMode = AutoScaleMode.Dpi; BackColor = Ink; ForeColor = Paper; FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false;
        try { Icon = Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location); } catch { }
    }
    protected Label Say(string s, int x, int y, int w, int h, float size, Color c, bool bold)
    {
        var l = new Label { Text = s, Left = x, Top = y, Width = w, Height = h, ForeColor = c, Font = new Font("Segoe UI", size, bold ? FontStyle.Bold : FontStyle.Regular) };
        Controls.Add(l); return l;
    }
    protected Button Btn(string s, int x, int y, int w, int h, bool main, EventHandler f)
    {
        var b = new Button { Text = s, Left = x, Top = y, Width = w, Height = h, FlatStyle = FlatStyle.Flat, BackColor = main ? Strong : Panel, ForeColor = Paper, Font = new Font("Segoe UI", main ? 11f : 9.5f, main ? FontStyle.Bold : FontStyle.Regular), Cursor = Cursors.Hand };
        b.FlatAppearance.BorderColor = main ? Strong : Line; b.Click += f; Controls.Add(b); return b;
    }
}

public class Setup : AppForm
{
    readonly TextBox folder = new TextBox(), page = new TextBox();
    readonly Label status = new Label();
    readonly Button install, remove, style, tool; readonly Label dims;
    readonly Timer timer = new Timer(); bool busy;

    Label Say(string s, int y, int h, float size, Color c, bool bold) { return Say(s, 24, y, 592, h, size, c, bold); }
    void Box(TextBox t, int y, int w) { t.Left = 24; t.Top = y; t.Width = w; t.BackColor = Panel; t.ForeColor = Paper; t.BorderStyle = BorderStyle.FixedSingle; t.Font = new Font("Segoe UI", 10f); Controls.Add(t); }
    static void Open(string what) { try { Process.Start(what); } catch (Exception e) { MessageBox.Show(what + "\n\n" + e.Message, "FFBot ACT"); } }

    public Setup()
    {
        Text = "FFBot ACT Setup 1.2"; ClientSize = new Size(640, 610); StartPosition = FormStartPosition.CenterScreen;

        Say("FFBot ACT", 16, 40, 20f, Paper, true).Width = 380;
        tool = Btn("", 416, 20, 200, 30, false, delegate { Open("https://bakabaotv.vercel.app/ffbot/act"); }); tool.Visible = false;
        Say(T("A damage meter for your FFBot stream. It only reads the game: fights, saves and leaderboard are untouched.",
               "Un compteur de dégâts pour ton stream FFBot. Il ne fait que lire le jeu : combats, sauvegardes et classement restent intacts."), 58, 40, 10f, Dim, false);

        Say(T("1.  The folder that contains FFBot.exe", "1.  Le dossier qui contient FFBot.exe"), 110, 24, 11f, Blue, true);
        Box(folder, 138, 470); folder.TextChanged += delegate { Look(); };
        Btn(T("Browse…", "Parcourir…"), 506, 136, 110, 30, false, delegate
        {
            using (var d = new FolderBrowserDialog { SelectedPath = folder.Text, Description = T("Folder that contains FFBot.exe", "Dossier qui contient FFBot.exe") }) if (d.ShowDialog(this) == DialogResult.OK) folder.Text = d.SelectedPath;
        });
        install = Btn(T("Install", "Installer"), 24, 178, 220, 42, true, delegate { Run(false); });
        remove = Btn(T("Uninstall", "Désinstaller"), 256, 178, 130, 42, false, delegate { Run(true); });
        status.Left = 24; status.Top = 230; status.Width = 592; status.Height = 42; status.Font = new Font("Segoe UI", 10f, FontStyle.Bold); Controls.Add(status);

        Say(T("2.  In OBS: Sources  +  Browser, tick “Local file”, then paste this path", "2.  Dans OBS : Sources  +  Navigateur, coche « Fichier local », puis colle ce chemin"), 284, 24, 11f, Blue, true);
        Box(page, 312, 470); page.ReadOnly = true;
        Btn(T("Copy", "Copier"), 506, 310, 110, 30, false, delegate { if (page.Text != "") try { Clipboard.SetText(page.Text); } catch { } });
        dims = Say("", 344, 22, 9.5f, Dim, false);

        Say(T("3.  Give it your look", "3.  Donne-lui ton style"), 382, 24, 11f, Blue, true);
        style = Btn(T("Look and colors…", "Style et couleurs…"), 24, 412, 210, 38, true, delegate { using (var f = new LookForm(Path.GetFullPath(Dir))) f.ShowDialog(this); Look(); });
        Btn(T("See a demo fight", "Voir un faux combat"), 246, 412, 180, 38, false, delegate { OpenLocal("demo.html"); });
        Btn(T("Step-by-step guide", "Tuto pas à pas"), 438, 412, 178, 38, false, delegate { OpenLocal("guide.html"); });

        Controls.Add(new Label { Left = 24, Top = 470, Width = 592, Height = 1, BackColor = Line });
        Say(T("FFBot is a free game made by Elbody. If you enjoy it, support Elbody first:", "FFBot est un jeu gratuit créé par Elbody. S’il te plaît, soutiens d’abord Elbody :"), 484, 22, 10f, Paper, false);
        Btn("Elbody · Patreon", 24, 512, 190, 36, true, delegate { Open("https://www.patreon.com/elbody"); });
        Btn("FFBot · itch.io", 226, 512, 130, 36, false, delegate { Open("https://elbody.itch.io/ffbot"); });
        Btn(T("FFBot Discord", "Discord FFBot"), 368, 512, 130, 36, false, delegate { Open("https://discord.gg/8HsSpdeUY9"); });
        Say(T("Damage meter by BakaBaoTV:", "Compteur fait par BakaBaoTV :"), 568, 22, 10f, Dim, false).Width = 220;
        Btn("Ko-fi", 256, 562, 100, 30, false, delegate { Open("https://ko-fi.com/bakabaotv"); });
        Btn("Twitch", 368, 562, 130, 30, false, delegate { Open("https://www.twitch.tv/bakabaotv"); });

        List<string> open = Mod.OpenGames();
        string here = AppDomain.CurrentDomain.BaseDirectory;
        folder.Text = open.Count > 0 ? Path.GetDirectoryName(open[0]) : Mod.IsGame(here) ? here.TrimEnd('\\') : "";
        timer.Interval = 2000; timer.Tick += delegate { Look(); }; timer.Start(); Look();
        Shown += async delegate { try { await Task.Run((Action)Mod.Check); } catch { } if (!IsDisposed) Look(); }; // offline: the tool works with the version it contains
    }

    string Dir { get { return folder.Text.Trim().Trim('"'); } }
    void OpenLocal(string name)
    {
        // before the install, the page is opened from a temporary copy
        string f = Path.Combine(Dir == "" ? "." : Dir, Mod.Folder, name);
        if (!File.Exists(f)) try
            {
                string tmp = Path.Combine(Path.GetTempPath(), "ffbot-act-preview");
                using (var zip = Mod.Payload())
                    foreach (var e in Mod.Files(zip)) { string to = Path.Combine(tmp, e.Key.Replace('/', '\\')); Directory.CreateDirectory(Path.GetDirectoryName(to)); e.Value.ExtractToFile(to, true); }
                f = Path.Combine(tmp, name);
            }
            catch (Exception x) { MessageBox.Show(this, x.Message, "FFBot ACT"); return; }
        Open(f);
    }
    void Look()
    {
        string s, have = "", last = ""; Color c = Dim; bool game = false, on = false, old = false;
        try
        {
            game = Mod.IsGame(Dir); on = game && Mod.IsInstalled(Dir); last = Mod.Latest; if (on) have = Mod.Installed(Dir); old = on && Mod.Newer(last, have);
            if (busy) { s = T("One moment…", "Un instant…"); c = Blue; }
            else if (Dir == "") s = T("Choose your FFBot folder.", "Choisis ton dossier FFBot.");
            else if (!game) { s = T("FFBot.exe is not in this folder.", "FFBot.exe n’est pas dans ce dossier."); c = Color.FromArgb(242, 163, 166); }
            else if (!on) s = T("Ready to install.", "Prêt à installer.");
            else if (old) { s = T("Version " + last + " is available" + (have == "" ? "" : ", you have " + have) + ". Your look is kept.", "La version " + last + " est disponible" + (have == "" ? "" : ", tu as la " + have) + ". Ton style est gardé."); c = Blue; }
            else if (Mod.IsRunning(Dir)) { s = T("Working: the mod is sending the fight to the meter.", "Ça marche : le mod envoie le combat au compteur."); c = Green; }
            else if (Mod.GameOpen(Dir)) { s = T("Installed. Close and reopen FFBot, then connect to your channel.", "Installé. Ferme et rouvre FFBot, puis connecte-toi à ta chaîne."); c = Blue; }
            else { s = T("Installed. Start FFBot and connect to your channel.", "Installé. Lance FFBot et connecte-toi à ta chaîne."); c = Blue; }
        }
        catch (Exception e) { s = e.Message; }
        status.Text = s; status.ForeColor = c; install.Enabled = game && !busy && !(on && Mod.Newer(have, last)); remove.Enabled = style.Enabled = on && !busy;
        install.Text = !on ? T("Install", "Installer") : old ? T("Update to ", "Mettre à jour en ") + last : T("Reinstall", "Réinstaller");
        tool.Visible = Mod.Newer(Mod.OnlineTool, "1.2"); tool.Text = T("New tool: ", "Nouvel outil : ") + Mod.OnlineTool;
        page.Text = on ? Mod.PagePath(Path.GetFullPath(Dir)) : "";
        string px = "320 × 560"; try { if (on) px = Theme.Read(Dir).Size; } catch { }
        dims.Text = T("Width × height: ", "Largeur × hauteur : ") + px + T(". The meter stays hidden until a fight starts.", ". Le compteur reste caché tant qu’aucun combat n’a commencé.");
    }
    async void Run(bool uninstall)
    {
        string dir = Dir; if (uninstall && Mod.GameOpen(dir)) { MessageBox.Show(this, T("Close FFBot first.", "Ferme d’abord FFBot."), "FFBot ACT"); return; }
        busy = true; Look();
        try
        {
            if (uninstall) Mod.Uninstall(dir);
            else
            {
                if (Mod.MustDownload) try { await Task.Run((Action)Mod.Download); }
                    catch (Exception e)
                    {   // first install: the version inside this tool is fine, the update can wait
                        if (Mod.Installed(dir) != "") throw new Exception(T("The new version could not be downloaded. Nothing was changed: try again in a few minutes.", "La nouvelle version n’a pas pu être téléchargée. Rien n’a changé : réessaie dans quelques minutes.") + "\n\n" + e.Message);
                    }
                if (IsDisposed) return;
                Mod.Install(dir);
            }
        }
        catch (UnauthorizedAccessException) { MessageBox.Show(this, T("Windows refuses to write in this folder. Move FFBot out of “Program Files” (for example to C:\\FFBot), then try again.", "Windows refuse d’écrire dans ce dossier. Sors FFBot de « Program Files » (par exemple dans C:\\FFBot), puis réessaie."), "FFBot ACT", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        catch (Exception e) { MessageBox.Show(this, e.Message, "FFBot ACT", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        busy = false; Look();
    }

    [STAThread]
    public static int Main(string[] a)
    {
        if (a.Length == 2 && (a[0] == "/install" || a[0] == "/uninstall"))
        {
            try { if (a[0] == "/install") Mod.Install(a[1]); else Mod.Uninstall(a[1]); return 0; } catch { return 1; }
        }
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false); Application.Run(new Setup()); return 0;
    }
}
