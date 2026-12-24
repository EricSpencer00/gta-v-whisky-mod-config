/* Checks the assumption behind fiber-fix, then loads the companion if named.
   Exit 0 when [TEB+0x20], read through gs:0x30, is the current fiber. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
int main(int argc,char **argv) {
    void *fiber=ConvertThreadToFiber(NULL),*through_teb;
    __asm__ volatile("movq %%gs:0x30,%0\n\tmovq 0x20(%0),%0":"=r"(through_teb));
    printf("fiber=%p via_teb=%p\n",fiber,through_teb);
    if(!fiber||fiber!=through_teb)return 1;
    if(argc>1&&!LoadLibraryA(argv[1])) {printf("load failed: %lu\n",GetLastError());return 2;}
    return 0;
}
