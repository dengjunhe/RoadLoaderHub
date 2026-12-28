using System;
using System.IO;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
class IconMaker {
    static Brush Paint(string hex){return new SolidColorBrush((Color)ColorConverter.ConvertFromString("#"+hex));}
    static byte[] Draw(int size){
        var v=new DrawingVisual();
        Brush ink=Paint("101C28"),ivory=Paint("FFF1CE"),gold=Paint("FFAD57");
        using(var c=v.RenderOpen()){
            c.PushTransform(new ScaleTransform(size/256.0,size/256.0));
            var shape=new RectangleGeometry(new Rect(5,5,246,246),56,56);
            c.DrawGeometry(ink,null,shape);
            c.PushClip(shape);
            c.DrawEllipse(new LinearGradientBrush(Color.FromRgb(255,194,93),Color.FromRgb(249,89,48),90),null,new Point(128,119),95,95);
            c.DrawGeometry(ink,null,Geometry.Parse("M0 72L43 76 52 102 76 107 89 133 119 141 137 141 173 125 184 98 196 98 202 87 256 82 256 256 0 256Z"));
            c.DrawGeometry(ivory,null,Geometry.Parse("M109 141L124 141 34 256 -20 256Z M132 141L147 141 276 256 222 256Z"));
            c.DrawGeometry(gold,null,Geometry.Parse("M125 154L131 154 133 173 123 173Z M121 192L135 192 140 239 116 239Z"));
            if(size>=48)c.DrawGeometry(ink,null,Geometry.Parse("M30 115H226V121H30Z M30 129H226V133H30Z"));
            c.Pop();c.Pop();
        }
        var b=new RenderTargetBitmap(size,size,96,96,PixelFormats.Pbgra32);b.Render(v);
        var e=new PngBitmapEncoder();e.Frames.Add(BitmapFrame.Create(b));
        using(var ms=new MemoryStream()){e.Save(ms);return ms.ToArray();}
    }
    [STAThread] static void Main(){
        int[] sizes={16,20,24,32,40,48,64,96,128,256};
        using(var w=new BinaryWriter(File.Create("RoadLoader/art/RoadLoader.ico"))){
            w.Write((short)0);w.Write((short)1);w.Write((short)sizes.Length);
            int pos=6+16*sizes.Length;
            foreach(int s in sizes){
                var data=Draw(s);
                w.Write((byte)s);w.Write((byte)s);w.Write((short)0);w.Write((short)1);w.Write((short)32);w.Write(data.Length);w.Write(pos);
                long back=w.BaseStream.Position;w.BaseStream.Position=pos;w.Write(data);pos+=data.Length;w.BaseStream.Position=back;
            }
        }
        File.WriteAllBytes("RoadLoader/art/RoadLoader.png",Draw(512));
    }
}
