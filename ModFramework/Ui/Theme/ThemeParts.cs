//----------------------------------------------------------------
//  ThemeParts.cs
//
//  Changelog:
//      Paulinchen  2026-12-11: Named in each part's help the parts it colors as MudBlazor themes use them
//                            - Let the gold follow the tertiary color instead of being a shade of the secondary one
//                            - Shared the HSL conversions with the theme model
//      Paulinchen  2026-12-03: Cut the parts to the twelve the player colors, every other role worked out from them here
//                            - Read the roles that follow another from theme_follows.json, which the scripts read too
//      Paulinchen  2026-12-02: Wrote the help of each part as a short label in plain words
//                            - Dropped the part of the game's window color, which follows Background now
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;

namespace MGQParadox.ModFramework.Ui.Theme;

/// <summary>
/// A part of the interface the Theme window gives a color: the role it sets and what it colors, for
/// the help line.
/// </summary>
/// <param name="Group">The heading it stands under, such as "Windows".</param>
/// <param name="Name">Its name, such as "Frame".</param>
/// <param name="Role">The role it sets.</param>
/// <param name="Help">What it colors, as the help line says it.</param>
internal sealed record ThemePart(string Group, string Name, string Role, string Help);

/// <summary>
/// A role worked out from a part's role: a shade of that role's color, as dark or light and as
/// muted as the look gives it, see <see cref="ThemeParts.Shade"/>.
/// </summary>
/// <param name="Role">The role worked out.</param>
/// <param name="From">The part's role it is worked out from.</param>
internal sealed record ThemeShade(string Role, string From);

/// <summary>
/// The role table: the parts the player colors in the Theme window, and how every other role the
/// interface draws with is worked out from them, with the roles that follow another from
/// theme_follows.json. Nothing else holds these relations.
/// </summary>
internal static class ThemeParts
{
    /// <summary>
    /// The parts in the order the window lists them under their headings.
    /// </summary>
    public static readonly IReadOnlyList<ThemePart> All =
    [
        new("Accents", "Primary", "primary", "Filled buttons, bars, checks, sliders, the selected tab, counts and the window backs."),
        new("Accents", "Secondary", "secondary", "Toggle groups and filters."),
        new("Accents", "Tertiary", "tertiary", "Upvotes and set names."),
        new("Alerts", "Info", "info", "Messages, new marks and updates."),
        new("Alerts", "Success", "success", "Messages about a success."),
        new("Alerts", "Warning", "warning", "Warning messages."),
        new("Alerts", "Error", "error", "Error messages."),
        new("Windows", "Frame", "edge", "Every border, and the plates of buttons."),
        new("Windows", "Outline", "rim", "The dark line around every border."),
        new("Windows", "Highlight", "picked", "The color of the selected row."),
        new("Windows", "Title", "title", "Window titles and headings."),
        new("Windows", "Text", "text", "The text and the faint text."),
    ];

    /// <summary>
    /// The roles worked out from a part's role, in the order they are worked out: the window backs,
    /// boxes, fields, gauge wells and scrollbar tracks are shades of Primary; the tabs not picked of
    /// Frame; the headings of Title; the faint text of Text; and the own name of Primary.
    /// </summary>
    public static readonly IReadOnlyList<ThemeShade> Shades =
    [
        new("back", "primary"), new("plate", "primary"), new("well", "primary"), new("field", "primary"), new("track", "primary"),
        new("tab", "edge"), new("heading", "title"), new("dim", "text"), new("own", "primary"),
    ];

    /// <summary>
    /// The file built into the library that tells which role takes which other role's color unless a
    /// look sets it, the framework's theme_follows.json.
    /// </summary>
    /// <remarks>The scripts read the same file to draw without the DLL, so the table has one owner.</remarks>
    private const string FollowsFile = "theme_follows.json";

    /// <summary>
    /// The roles that take another role's color unless a look sets them, by role.
    /// </summary>
    public static readonly IReadOnlyDictionary<string, string> Follows = ReadFollows();

    /// <summary>
    /// Reads the roles that follow another from <see cref="FollowsFile"/>.
    /// </summary>
    /// <returns>The role each follows, by role.</returns>
    private static Dictionary<string, string> ReadFollows()
    {
        using Stream stream = typeof(ThemeParts).Assembly.GetManifestResourceStream(FollowsFile)
            ?? throw new InvalidOperationException($"{FollowsFile} is not built into the library.");
        using JsonDocument document = JsonDocument.Parse(stream);
        return document.RootElement.EnumerateObject().ToDictionary(role => role.Name, role => role.Value.GetString() ?? string.Empty, StringComparer.Ordinal);
    }

    /// <summary>
    /// Finds a part by its name, ignoring case.
    /// </summary>
    /// <param name="name">The name.</param>
    /// <returns>The part, null for none.</returns>
    public static ThemePart? Find(string name) => All.FirstOrDefault(part => string.Equals(part.Name, name.Trim(), StringComparison.OrdinalIgnoreCase));

    /// <summary>
    /// Finds the part that sets a role.
    /// </summary>
    /// <param name="role">The role.</param>
    /// <returns>The part, null for a role no part sets.</returns>
    public static ThemePart? Setting(string role) => All.FirstOrDefault(part => part.Role == role);

    /// <summary>
    /// Works a shade out anew once the color it is worked out from changed: it takes that color's
    /// hue, its saturation moves as far as that color's, and its lightness keeps its place between
    /// that color's lightness and black, or white for a shade lighter than it; it keeps its own alpha.
    /// </summary>
    /// <remarks>A shade scaled toward the end it lies on never runs past black or white, as a plain
    /// lightness difference would for a light part.</remarks>
    /// <param name="shade">The shade before.</param>
    /// <param name="from">The color it was worked out from.</param>
    /// <param name="to">That color now.</param>
    /// <returns>The shade now.</returns>
    public static Rgba Shade(Rgba shade, Rgba from, Rgba to)
    {
        (_, double saturation, double lightness) = Hsl(shade);
        (_, double fromSaturation, double fromLightness) = Hsl(from);
        (double toHue, double toSaturation, double toLightness) = Hsl(to);
        double shifted = lightness == fromLightness ? toLightness
            : lightness < fromLightness ? lightness * toLightness / fromLightness
            : 1 - ((1 - lightness) * (1 - toLightness) / (1 - fromLightness));
        return FromHsl(toHue, Math.Clamp(saturation + toSaturation - fromSaturation, 0, 1), shifted, shade.Alpha);
    }

    /// <summary>
    /// Tells a color's hue in degrees, saturation and lightness, each of the last two from 0 to 1; a
    /// grey has the hue 0.
    /// </summary>
    /// <param name="color">The color.</param>
    /// <returns>Its hue, saturation and lightness.</returns>
    internal static (double Hue, double Saturation, double Lightness) Hsl(Rgba color)
    {
        double red = color.Red / 255.0;
        double green = color.Green / 255.0;
        double blue = color.Blue / 255.0;
        double most = Math.Max(red, Math.Max(green, blue));
        double least = Math.Min(red, Math.Min(green, blue));
        double lightness = (most + least) / 2;
        double spread = most - least;
        if (spread == 0)
        {
            return (0, 0, lightness);
        }

        double saturation = spread / (1 - Math.Abs((2 * lightness) - 1));
        double hue = most == red ? ((green - blue) / spread) % 6 : most == green ? ((blue - red) / spread) + 2 : ((red - green) / spread) + 4;
        return (hue * 60, saturation, lightness);
    }

    /// <summary>
    /// Makes a color of a hue in degrees, a saturation and a lightness, each of the last two from 0
    /// to 1.
    /// </summary>
    /// <param name="hue">The hue, any number of degrees.</param>
    /// <param name="saturation">The saturation.</param>
    /// <param name="lightness">The lightness.</param>
    /// <param name="alpha">The alpha.</param>
    /// <returns>The color.</returns>
    internal static Rgba FromHsl(double hue, double saturation, double lightness, int alpha)
    {
        double turned = ((hue % 360) + 360) % 360 / 60;
        double chroma = (1 - Math.Abs((2 * lightness) - 1)) * saturation;
        double second = chroma * (1 - Math.Abs((turned % 2) - 1));
        (double red, double green, double blue) = (int)turned switch
        {
            0 => (chroma, second, 0.0),
            1 => (second, chroma, 0.0),
            2 => (0.0, chroma, second),
            3 => (0.0, second, chroma),
            4 => (second, 0.0, chroma),
            _ => (chroma, 0.0, second),
        };
        double lift = lightness - (chroma / 2);
        return new Rgba(Part(red + lift), Part(green + lift), Part(blue + lift), alpha);
    }

    /// <summary>
    /// Turns a part of a color from 0 to 1 into 0 to 255.
    /// </summary>
    /// <param name="share">The part.</param>
    /// <returns>The part, rounded.</returns>
    private static int Part(double share) => Math.Clamp((int)Math.Round(share * 255), 0, 255);
}
