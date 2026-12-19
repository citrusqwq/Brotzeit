#import <Cocoa/Cocoa.h>
#include <unistd.h>
int main(int argc, char **argv) {
 @autoreleasepool {
  NSString *app = @"/Applications/Godot.app/Contents/MacOS/Godot";
  NSString *path = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"Spiel"];
  const char *runtime = app.fileSystemRepresentation;
  if (access(runtime, X_OK)==0 && chdir(path.fileSystemRepresentation)==0) {
    if (argc==3 && !strcmp(argv[1],"--check") && !strncmp(argv[2],"out=",4)){
     execl(runtime,runtime,"--path",path.fileSystemRepresentation,"--quit-after","750","--","--check",argv[2],NULL);
    } else {
     execl(runtime,runtime,"--path",path.fileSystemRepresentation,NULL);
    }
  }
  [NSApplication sharedApplication];
  NSAlert *msg=[NSAlert new];
  msg.messageText=@"Brotzeit";
  msg.informativeText=@"请检查“应用程序”中的 Godot.app 是否可用，也可以直接从 Godot 打开 Spiel/project.godot。";
  [msg runModal];
 }
 return 1;
}
