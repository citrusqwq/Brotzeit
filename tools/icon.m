#import <AppKit/AppKit.h>
static void color(int c){[[NSColor colorWithSRGBRed:((c>>16)&255)/255.0 green:((c>>8)&255)/255.0 blue:(c&255)/255.0 alpha:1] set];}
static void rect(CGFloat x,CGFloat y,CGFloat w,CGFloat h,CGFloat r,int c){
 color(c); [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x,y,w,h) xRadius:r yRadius:r] fill];}
int main(void){
 @autoreleasepool {
 int sizes[]={16,32,128,256,512};
 for(int i=0;i<5;i++)for(int j=1;j<=2;j++){
  int s=sizes[i]*j;
  NSBitmapImageRep *bmp=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:s pixelsHigh:s bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
  [NSGraphicsContext saveGraphicsState];
  [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bmp]];
  NSAffineTransform *a=[NSAffineTransform transform];[a scaleBy:s/1024.];[a concat];
  rect(52,48,920,920,214,0x0d1523);rect(53,78,918,890,209,0x223653);
  a=[NSAffineTransform transform];[a translateXBy:512 yBy:514];[a rotateByDegrees:24];[a concat];
  NSAffineTransform *base=[a copy];
  for(int n=3;n>=0;n--){
   a=[NSAffineTransform transform];[a translateXBy:(n-1.5)*93 yBy:n*18];[a concat];
   rect(-203,-235,406,402,52,0x773b1c);rect(-233,-11,466,246,112,0xa8592a);
   rect(-189,-215,378,380,47,0xda893b);rect(-217,4,434,213,104,0xda893b);
   rect(-160,-186,320,339,35,0xffe6aa);rect(-189,20,378,170,80,0xffe6aa);
   if(n==0){color(0xe4b975);for(int k=0;k<8;k++){int r=k%3*6+14;[[NSBezierPath bezierPathWithOvalInRect:NSMakeRect((k*83)%242-127,(k*53)%293-141,r,r)] fill];}}
   [a invert];[a concat];
  }
  [base invert];[base concat];
  a=[NSAffineTransform transform];[a translateXBy:725 yBy:335];[a rotateByDegrees:-12];[a concat];
  rect(-130,-178,260,339,13,0x7d4827);
  rect(-130,-165,260,339,13,0xfff4db);
  rect(-95,109,190,20,6,0x482919);
  rect(-95,49,116,17,5,0xc0a37a);
  rect(-95,-4,177,17,5,0xc0a37a);
  color(0x157866);
  NSBezierPath *path=[NSBezierPath bezierPath];
  [path moveToPoint:NSMakePoint(-72,-73)];
  [path lineToPoint:NSMakePoint(-21,-119)];
  [path lineToPoint:NSMakePoint(78,-32)];
  [path setLineWidth:27];[path stroke];
  [NSGraphicsContext restoreGraphicsState];
  NSString *f=[NSString stringWithFormat:@"local/Icon.iconset/icon_%dx%d%@.png",sizes[i],sizes[i],j==1?@"":@"@2x"];
  [[bmp representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:f atomically:YES];
 }
 }
 return 0;
}

