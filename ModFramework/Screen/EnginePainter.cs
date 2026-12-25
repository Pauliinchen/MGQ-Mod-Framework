//----------------------------------------------------------------
//  EnginePainter.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Created
//
//----------------------------------------------------------------

using System;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Runtime.Intrinsics;
using System.Runtime.Intrinsics.X86;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// Draws pictures over others in the engine's place, four pixels at once and to the last bit as the
/// engine does. The engine writes a routine for each kind of drawing into a buffer and calls it with
/// the place and the size it worked out; <see cref="EnginePatch"/> has it ask here for that routine
/// first, and the kinds not drawn here go on to the engine's own writer.
/// </summary>
internal static unsafe class EnginePainter
{
    /// <summary>The flag of every drawing, set by the engine's bitmaps.</summary>
    private const uint Drawing = 0x80000000;

    /// <summary>The flag of a drawing by each pixel's alpha.</summary>
    private const uint ByAlpha = 0x800;

    /// <summary>The flag of a drawing at an opacity.</summary>
    private const uint ByOpacity = 0x10;

    /// <summary>The flag of a drawing onto a picture that has alphas of its own.</summary>
    private const uint OntoPicture = 0x20;

    /// <summary>The bits of the blend type.</summary>
    private const uint BlendType = 7;

    /// <summary>The bytes of the call's distance.</summary>
    private const int DistanceAt = 6;

    /// <summary>The most pixels of a stretched row worked at once.</summary>
    private const int StretchedPart = 1024;

    /// <summary>
    /// The routine written into the engine's buffer: it hands the address of its own arguments to a
    /// method here (lea eax,[esp+4]; push eax; call; add esp,4; ret).
    /// </summary>
    private static readonly byte[] HandOver = [0x8D, 0x44, 0x24, 0x04, 0x50, 0xE8, 0, 0, 0, 0, 0x83, 0xC4, 0x04, 0xC3];

    /// <summary>The engine's writers of the routines without and with a stretch.</summary>
    private static delegate* unmanaged[Cdecl]<byte*, uint, int, void> plain, stretched;

    /// <summary>
    /// Gets the writer that stands in for the engine's of the routines without a stretch.
    /// </summary>
    public static nint PlainWriter => (nint)(delegate* unmanaged[Cdecl]<byte*, uint, int, void>)&WritePlain;

    /// <summary>
    /// Gets the writer that stands in for the engine's of the routines with a stretch.
    /// </summary>
    public static nint StretchedWriter => (nint)(delegate* unmanaged[Cdecl]<byte*, uint, int, void>)&WriteStretched;

    /// <summary>
    /// Takes the engine's own writers, for the kinds of drawing not drawn here.
    /// </summary>
    /// <param name="plainWriter">Its writer of the routines without a stretch.</param>
    /// <param name="stretchedWriter">Its writer of those with one.</param>
    public static void Take(nint plainWriter, nint stretchedWriter)
    {
        plain = (delegate* unmanaged[Cdecl]<byte*, uint, int, void>)plainWriter;
        stretched = (delegate* unmanaged[Cdecl]<byte*, uint, int, void>)stretchedWriter;
    }

    /// <summary>
    /// Draws a part of a Bitmap into a box of another as Bitmap#blt and Bitmap#stretch_blt do, whole;
    /// what lies outside either Bitmap is left out.
    /// </summary>
    /// <param name="to">The first pixel <see cref="GamePictures.Pixels"/> finds of the Bitmap drawn onto.</param>
    /// <param name="toSize">Its size.</param>
    /// <param name="box">The box.</param>
    /// <param name="from">The first pixel of the Bitmap drawn.</param>
    /// <param name="fromSize">Its size.</param>
    /// <param name="part">The part of it.</param>
    public static void Copy(uint* to, ScreenSize toSize, Box box, uint* from, ScreenSize fromSize, Box part)
    {
        if (part.X < 0 || part.Y < 0 || part.Width <= 0 || part.Height <= 0 || box.X < 0 || box.Y < 0 || box.Width <= 0 || box.Height <= 0)
        {
            return;
        }

        ulong columnStep = StepOf(part.Width, box.Width), rowStep = StepOf(part.Height, box.Height);
        var stretch = new Stretch { ColumnParts = (uint)columnStep, ColumnWhole = (uint)(columnStep >> 32), RowParts = (uint)rowStep, RowWhole = (uint)(rowStep >> 32) };
        var drawn = new Drawn
        {
            Flags = Drawing | ByAlpha | ByOpacity | OntoPicture,
            Width = Math.Min(Inside(box.Width, columnStep, fromSize.Width - part.X), toSize.Width - box.X),
            Height = Math.Min(Inside(box.Height, rowStep, fromSize.Height - part.Y), toSize.Height - box.Y),
            Opacity = EngineBlend.Whole,
            FromPitch = -fromSize.Width * sizeof(uint),
            Stretch = &stretch,
        };
        if (drawn.Width <= 0 || drawn.Height <= 0)
        {
            return;
        }

        drawn.To = (byte*)(GamePictures.Row(to, toSize.Width, toSize.Height, box.Y) + box.X);
        drawn.From = (byte*)(GamePictures.Row(from, fromSize.Width, fromSize.Height, part.Y) + part.X);
        drawn.ToSkip = -(toSize.Width + drawn.Width) * sizeof(uint);
        drawn.FromSkip = drawn.FromPitch - (drawn.Width * sizeof(uint));
        Draw<EngineBlend.Picture>(&drawn, part.Width != box.Width || part.Height != box.Height);
    }

    /// <summary>
    /// Works out the engine's step from a pixel of a stretched picture to the next.
    /// </summary>
    /// <param name="length">The picture's pixels along the side.</param>
    /// <param name="drawn">The pixels it is drawn at.</param>
    /// <returns>The step in parts of 2 to the 32nd.</returns>
    private static ulong StepOf(int length, int drawn) => ((ulong)length << 32) / (uint)drawn;

    /// <summary>
    /// Tells how many of a side's pixels are taken from inside the picture.
    /// </summary>
    /// <param name="drawn">The side's pixels.</param>
    /// <param name="step">The step from one to the next.</param>
    /// <param name="inside">The picture's pixels from the part's start on.</param>
    /// <returns>The pixels.</returns>
    private static int Inside(int drawn, ulong step, int inside) => inside <= 0 ? 0 : (int)Math.Min((uint)drawn, ((((ulong)inside << 32) - 1) / step) + 1);

    /// <summary>
    /// Tells whether a kind of drawing is drawn here: by each pixel's alpha, at an opacity or not,
    /// blended, added or taken away, without a tone, a color, a mask, smoothing or a mirrored picture.
    /// </summary>
    /// <param name="flags">The drawing's flags.</param>
    /// <param name="mirrored">Whether the picture is mirrored.</param>
    /// <returns>Whether it is.</returns>
    internal static bool Draws(uint flags, bool mirrored)
    {
        uint type = flags & BlendType;
        return !mirrored && type <= 2 && (flags & ~(ByOpacity | OntoPicture | BlendType)) == (Drawing | ByAlpha) && (type == 0 || (flags & OntoPicture) == 0);
    }

    /// <summary>
    /// Writes a routine without a stretch.
    /// </summary>
    /// <param name="buffer">The engine's buffer.</param>
    /// <param name="flags">The drawing's flags.</param>
    /// <param name="mirrored">1 for a mirrored picture, else 0.</param>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvCdecl)])]
    private static void WritePlain(byte* buffer, uint flags, int mirrored)
    {
        if (Draws(flags, mirrored != 0))
        {
            Write(buffer, &DrawPlain);
        }
        else
        {
            plain(buffer, flags, mirrored);
        }
    }

    /// <summary>
    /// Writes a routine with a stretch.
    /// </summary>
    /// <param name="buffer">The engine's buffer.</param>
    /// <param name="flags">The drawing's flags.</param>
    /// <param name="mirrored">1 for a mirrored picture, else 0.</param>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvCdecl)])]
    private static void WriteStretched(byte* buffer, uint flags, int mirrored)
    {
        if (Draws(flags, mirrored != 0))
        {
            Write(buffer, &DrawStretched);
        }
        else
        {
            stretched(buffer, flags, mirrored);
        }
    }

    /// <summary>
    /// Writes the routine that hands its arguments to a method here.
    /// </summary>
    /// <param name="buffer">The engine's buffer.</param>
    /// <param name="method">The method.</param>
    private static void Write(byte* buffer, delegate* unmanaged[Cdecl]<Drawn*, void> method)
    {
        HandOver.CopyTo(new Span<byte>(buffer, HandOver.Length));
        Unsafe.WriteUnaligned(buffer + DistanceAt, (int)((byte*)method - (buffer + DistanceAt + sizeof(int))));
    }

    /// <summary>
    /// Draws a picture over another at its own size.
    /// </summary>
    /// <param name="drawn">What the engine worked out.</param>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvCdecl)])]
    private static void DrawPlain(Drawn* drawn) => Draw(drawn, false);

    /// <summary>
    /// Draws a picture over another stretched, each pixel its nearest.
    /// </summary>
    /// <param name="drawn">What the engine worked out.</param>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvCdecl)])]
    private static void DrawStretched(Drawn* drawn) => Draw(drawn, true);

    /// <summary>
    /// Draws a picture over another the way the drawing's flags name.
    /// </summary>
    /// <param name="drawn">What the engine worked out.</param>
    /// <param name="stretch">Whether it is stretched.</param>
    private static void Draw(Drawn* drawn, bool stretch)
    {
        switch (drawn->Flags & (BlendType | OntoPicture))
        {
            case OntoPicture:
                Draw<EngineBlend.Picture>(drawn, stretch);
                break;
            case 0:
                Draw<EngineBlend.Screen>(drawn, stretch);
                break;
            case 1:
                Draw<EngineBlend.Added>(drawn, stretch);
                break;
            default:
                Draw<EngineBlend.Taken>(drawn, stretch);
                break;
        }
    }

    /// <summary>
    /// Draws a picture over another one way.
    /// </summary>
    /// <typeparam name="TWay">The way.</typeparam>
    /// <param name="drawn">What the engine worked out.</param>
    /// <param name="stretch">Whether it is stretched.</param>
    private static void Draw<TWay>(Drawn* drawn, bool stretch)
        where TWay : struct, IEngineWay
    {
        if (drawn->Width <= 0 || drawn->Height <= 0)
        {
            return;
        }

        if (!stretch)
        {
            Rows<TWay>(drawn);
        }
        else if (OntoItself(drawn))
        {
            PixelsStretched<TWay>(drawn);
        }
        else
        {
            RowsStretched<TWay>(drawn);
        }
    }

    /// <summary>
    /// Draws the rows of a picture at its own size.
    /// </summary>
    /// <typeparam name="TWay">The way they blend.</typeparam>
    /// <param name="drawn">What the engine worked out.</param>
    private static void Rows<TWay>(Drawn* drawn)
        where TWay : struct, IEngineWay
    {
        byte* to = drawn->To;
        byte* from = drawn->From;
        int width = drawn->Width;
        for (int row = 0; row < drawn->Height; row++)
        {
            // A picture drawn onto itself a few pixels to the right repeats them, which only pixel by pixel does.
            long ahead = to - from;
            if (ahead > 0 && ahead < EngineBlend.Group * sizeof(uint))
            {
                for (int at = 0; at < width; at++)
                {
                    EngineBlend.Row<TWay>((uint*)to + at, (uint*)from + at, 1, drawn->Opacity);
                }
            }
            else
            {
                EngineBlend.Row<TWay>((uint*)to, (uint*)from, width, drawn->Opacity);
            }

            to += (width * sizeof(uint)) + drawn->ToSkip;
            from += (width * sizeof(uint)) + drawn->FromSkip;
        }
    }

    /// <summary>
    /// Draws the rows of a stretched picture, a part of their width after another: the part's columns
    /// are worked out once, then each row is gathered and drawn.
    /// </summary>
    /// <remarks>The room for a row is not cleared first, which would cost a small piece more than its drawing.</remarks>
    /// <typeparam name="TWay">The way they blend.</typeparam>
    /// <param name="drawn">What the engine worked out.</param>
    [SkipLocalsInit]
    private static void RowsStretched<TWay>(Drawn* drawn)
        where TWay : struct, IEngineWay
    {
        int* columns = stackalloc int[StretchedPart];
        var groups = stackalloc ColumnGroup[StretchedPart / EngineBlend.Group];
        uint* gathered = stackalloc uint[StretchedPart];
        Stretch stretch = *drawn->Stretch;
        ulong across = stretch.Column;
        int pitch = (drawn->Width * sizeof(uint)) + drawn->ToSkip;
        for (int first = 0; first < drawn->Width; first += StretchedPart)
        {
            int count = Math.Min(drawn->Width - first, StretchedPart);
            for (int at = 0; at < count; at++)
            {
                columns[at] = (int)(across >> 32);
                across += stretch.ColumnStep;
            }

            bool grouped = MakeGroups(columns, count, groups);
            ulong down = drawn->RowPart;
            byte* to = drawn->To + (first * sizeof(uint));
            int before = -1;
            for (int row = 0; row < drawn->Height; row++)
            {
                int at = (int)(down >> 32);
                if (at != before)
                {
                    Gather((uint*)(drawn->From + ((nint)at * drawn->FromPitch)), columns, grouped ? groups : null, gathered, count);
                    before = at;
                }

                EngineBlend.Row<TWay>((uint*)to, gathered, count, drawn->Opacity);
                to += pitch;
                down += stretch.RowStep;
            }
        }
    }

    /// <summary>
    /// Tells whether a stretched picture is drawn onto pixels it is taken from.
    /// </summary>
    /// <param name="drawn">What the engine worked out.</param>
    /// <returns>Whether it is.</returns>
    private static bool OntoItself(Drawn* drawn)
    {
        Stretch* stretch = drawn->Stretch;
        nint toLast = (nint)(drawn->Height - 1) * ((drawn->Width * sizeof(uint)) + drawn->ToSkip);
        nint fromLast = (nint)((drawn->RowPart + ((ulong)(drawn->Height - 1) * stretch->RowStep)) >> 32) * drawn->FromPitch;
        nint fromWidth = (nint)((stretch->Column + ((ulong)(drawn->Width - 1) * stretch->ColumnStep)) >> 32) + 1;
        return drawn->To + Math.Min(0, toLast) < drawn->From + Math.Max(0, fromLast) + (fromWidth * sizeof(uint))
               && drawn->From + Math.Min(0, fromLast) < drawn->To + Math.Max(0, toLast) + ((nint)drawn->Width * sizeof(uint));
    }

    /// <summary>
    /// Draws a stretched picture pixel by pixel, as the engine does, for one drawn onto itself: what is
    /// drawn first is taken again.
    /// </summary>
    /// <typeparam name="TWay">The way they blend.</typeparam>
    /// <param name="drawn">What the engine worked out.</param>
    private static void PixelsStretched<TWay>(Drawn* drawn)
        where TWay : struct, IEngineWay
    {
        ulong down = drawn->RowPart;
        byte* to = drawn->To;
        for (int row = 0; row < drawn->Height; row++)
        {
            uint* from = (uint*)(drawn->From + ((nint)(down >> 32) * drawn->FromPitch));
            ulong across = drawn->Stretch->Column;
            for (int at = 0; at < drawn->Width; at++)
            {
                EngineBlend.Row<TWay>((uint*)to + at, from + (across >> 32), 1, drawn->Opacity);
                across += drawn->Stretch->ColumnStep;
            }

            to += (drawn->Width * sizeof(uint)) + drawn->ToSkip;
            down += drawn->Stretch->RowStep;
        }
    }

    /// <summary>
    /// Works out how each four neighbouring pixels of an enlarged row are gathered at once.
    /// </summary>
    /// <param name="columns">Each pixel's column of the picture.</param>
    /// <param name="count">The pixels.</param>
    /// <param name="groups">Where the groups go.</param>
    /// <returns>Whether they are; false on a processor that cannot, where four pixels lie further apart,
    /// or in a row of fewer than four columns, which has no four pixels to read.</returns>
    private static bool MakeGroups(int* columns, int count, ColumnGroup* groups)
    {
        int last = columns[count - 1] - (EngineBlend.Group - 1);
        if (!Ssse3.IsSupported || last < columns[0])
        {
            return false;
        }

        for (int at = 0; at <= count - EngineBlend.Group; at += EngineBlend.Group)
        {
            int start = Math.Min(columns[at], last);
            if (columns[at + EngineBlend.Group - 1] - start >= EngineBlend.Group)
            {
                return false;
            }

            // Each pixel's four bytes, counted from its column's first.
            Vector128<uint> places = Vector128.Create((uint)(columns[at] - start), (uint)(columns[at + 1] - start), (uint)(columns[at + 2] - start), (uint)(columns[at + 3] - start));
            groups[at / EngineBlend.Group] = new ColumnGroup(start, ((places * 0x04040404u) + Vector128.Create(0x03020100u)).AsByte());
        }

        return true;
    }

    /// <summary>
    /// Gathers the pixels of a row at the columns.
    /// </summary>
    /// <param name="from">The row.</param>
    /// <param name="columns">Each pixel's column.</param>
    /// <param name="groups">The columns in fours, <see langword="null"/> where they are gathered one by one.</param>
    /// <param name="into">Where the pixels go.</param>
    /// <param name="count">The pixels.</param>
    private static void Gather(uint* from, int* columns, ColumnGroup* groups, uint* into, int count)
    {
        int at = 0;
        if (Ssse3.IsSupported && groups != null)
        {
            for (; at <= count - EngineBlend.Group; at += EngineBlend.Group)
            {
                ColumnGroup* group = groups + (at / EngineBlend.Group);
                Ssse3.Shuffle(Vector128.Load(from + group->Start).AsByte(), group->Order).AsUInt32().Store(into + at);
            }
        }

        for (; at < count; at++)
        {
            into[at] = from[columns[at]];
        }
    }

    /// <summary>
    /// How four neighbouring pixels of an enlarged row are taken from four of the picture.
    /// </summary>
    /// <param name="Start">The first column read.</param>
    /// <param name="Order">Which byte of the four read each byte takes.</param>
    private readonly record struct ColumnGroup(int Start, Vector128<byte> Order);

    /// <summary>
    /// What the engine hands a drawing's routine, in its order.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    internal struct Drawn
    {
        /// <summary>The drawing's flags.</summary>
        public uint Flags;

        /// <summary>The first pixel drawn onto.</summary>
        public byte* To;

        /// <summary>The first pixel drawn.</summary>
        public byte* From;

        /// <summary>The bytes from the end of a row drawn onto to the next one's start.</summary>
        public int ToSkip;

        /// <summary>The bytes from the end of a row drawn to the next one's start.</summary>
        public int FromSkip;

        /// <summary>The bytes from a row of the picture to the next.</summary>
        public int FromPitch;

        /// <summary>The pixels drawn across.</summary>
        public int Width;

        /// <summary>The pixels drawn down.</summary>
        public int Height;

        /// <summary>The opacity, 0 to 255, whole without <see cref="ByOpacity"/>.</summary>
        public uint Opacity;

        /// <summary>What the drawings not drawn here take.</summary>
        public fixed int Others[8];

        /// <summary>The stretch, for a stretched picture.</summary>
        public Stretch* Stretch;

        /// <summary>The first row's place between two rows of the picture, in parts of 2 to the 32nd.</summary>
        public uint RowPart;
    }

    /// <summary>
    /// The engine's steps through a stretched picture, in pixels and parts of 2 to the 32nd.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    internal struct Stretch
    {
        /// <summary>The first column's place between two columns.</summary>
        public uint Column;

        /// <summary>The first row's place between two rows.</summary>
        public uint Row;

        /// <summary>The parts of the step from a column to the next.</summary>
        public uint ColumnParts;

        /// <summary>The whole columns of it.</summary>
        public uint ColumnWhole;

        /// <summary>The parts of the step from a row to the next.</summary>
        public uint RowParts;

        /// <summary>The whole rows of it.</summary>
        public uint RowWhole;

        /// <summary>Gets the step from a column to the next.</summary>
        public readonly ulong ColumnStep => ((ulong)ColumnWhole << 32) | ColumnParts;

        /// <summary>Gets the step from a row to the next.</summary>
        public readonly ulong RowStep => ((ulong)RowWhole << 32) | RowParts;
    }
}
