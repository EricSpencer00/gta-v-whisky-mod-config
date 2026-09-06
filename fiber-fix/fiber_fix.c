/* Story Mode compatibility fix for the pinned Script Hook V build on macOS Wine.
   Only process memory is changed. The original ScriptHookV.dll stays on disk. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <string.h>
#include <wchar.h>
#include "sha256.h"

static HANDLE log_file=INVALID_HANDLE_VALUE;
static HMODULE self_module;
static const unsigned char expected_sha[32]={
    0x12,0x6b,0xe5,0x7c,0xa9,0xdc,0xa0,0x0e,0x47,0x1f,0x9d,0xe6,0x11,0x76,0x60,0x09,
    0xc9,0x00,0xaa,0xd8,0x8f,0x89,0xae,0x6c,0x29,0x26,0xec,0x62,0xe5,0xaa,0xeb,0x4f
};
static const unsigned char original[9]={0x65,0x48,0x8b,0x04,0x25,0x20,0,0,0};
static const unsigned char replacement[9]={0xe8,0xa4,0x92,0x04,0,0x90,0x90,0x90,0x90};
/* mov rax,gs:[30h]; mov rax,[rax+20h]; ret -- preserve flags and other registers. */
static const unsigned char thunk[14]={0x65,0x48,0x8b,0x04,0x25,0x30,0,0,0,0x48,0x8b,0x40,0x20,0xc3};

static void note(const char *text) {
    DWORD written;
    if(log_file!=INVALID_HANDLE_VALUE) {WriteFile(log_file,text,(DWORD)strlen(text),&written,NULL);FlushFileBuffers(log_file);}
}
static BOOL sibling_path(const wchar_t *name,wchar_t path[MAX_PATH]) {
    DWORD n=GetModuleFileNameW(self_module,path,MAX_PATH);
    if(!n||n>=MAX_PATH)return FALSE;
    wchar_t *last=wcsrchr(path,L'\\');
    if(!last||((size_t)(last+1-path)+wcslen(name)>=MAX_PATH))return FALSE;
    wcscpy(last+1,name);return TRUE;
}
static BOOL hash_matches(const wchar_t *path) {
    unsigned char block[4096],digest[32];DWORD size;BOOL ok;Sha256 s;
    HANDLE file=CreateFileW(path,GENERIC_READ,FILE_SHARE_READ,NULL,OPEN_EXISTING,FILE_ATTRIBUTE_NORMAL,NULL);
    if(file==INVALID_HANDLE_VALUE)return FALSE;
    sha256_init(&s);
    for(;;) {ok=ReadFile(file,block,sizeof block,&size,NULL);if(!ok||!size)break;sha256_update(&s,block,size);}
    CloseHandle(file);if(!ok)return FALSE;
    sha256_final(&s,digest);return memcmp(digest,expected_sha,32)==0;
}
static void install_fix(void) {
    wchar_t path[MAX_PATH],loaded_path[MAX_PATH];DWORD saved_site,saved_cave,unused;
    unsigned char zeros[sizeof thunk]={0};
    HMODULE ntdll=GetModuleHandleW(L"ntdll.dll");
    if(!ntdll||!GetProcAddress(ntdll,"wine_get_version")) {note("SKIP: Wine runtime not detected.\r\n");return;}
    if(!sibling_path(L"ScriptHookV.dll",path)||!hash_matches(path)) {note("REFUSED: ScriptHookV.dll is absent or does not match the supported pristine SHA-256.\r\n");return;}
    HMODULE module=LoadLibraryW(path);
    if(!module) {note("REFUSED: ScriptHookV.dll could not be loaded.\r\n");return;}
    DWORD n=GetModuleFileNameW(module,loaded_path,MAX_PATH);
    if(!n||n>=MAX_PATH||_wcsicmp(path,loaded_path)) {note("REFUSED: a different ScriptHookV.dll was already loaded.\r\n");return;}
    unsigned char *base=(unsigned char *)module;
    IMAGE_DOS_HEADER *dos=(IMAGE_DOS_HEADER *)base;
    if(dos->e_magic!=IMAGE_DOS_SIGNATURE||dos->e_lfanew<=0||dos->e_lfanew>4096) {note("REFUSED: unexpected DOS header.\r\n");return;}
    IMAGE_NT_HEADERS64 *pe=(IMAGE_NT_HEADERS64 *)(base+dos->e_lfanew);
    if(pe->Signature!=IMAGE_NT_SIGNATURE||pe->FileHeader.Machine!=IMAGE_FILE_MACHINE_AMD64||
       pe->OptionalHeader.Magic!=IMAGE_NT_OPTIONAL_HDR64_MAGIC||pe->OptionalHeader.SizeOfImage!=0x1f1000) {
        note("REFUSED: unexpected PE image.\r\n");return;
    }
    unsigned char *site=base+0x22b7,*cave=base+0x4b560;
    if(memcmp(site,original,sizeof original)||memcmp(cave,zeros,sizeof zeros)) {
        note("REFUSED: instruction or executable padding already changed.\r\n");return;
    }
    MEMORY_BASIC_INFORMATION region;
    if(VirtualQuery(cave,&region,sizeof region)!=sizeof region||region.State!=MEM_COMMIT||
       region.AllocationBase!=module||((ULONG_PTR)cave+sizeof thunk>(ULONG_PTR)region.BaseAddress+region.RegionSize)) {
        note("REFUSED: thunk location is not mapped in the expected image.\r\n");return;
    }
    if(!VirtualProtect(cave,sizeof thunk,PAGE_EXECUTE_READWRITE,&saved_cave)) {note("REFUSED: cannot protect thunk memory.\r\n");return;}
    if(!VirtualProtect(site,sizeof replacement,PAGE_EXECUTE_READWRITE,&saved_site)) {
        VirtualProtect(cave,sizeof thunk,saved_cave,&unused);note("REFUSED: cannot protect instruction memory.\r\n");return;
    }
    /* ASI loader is still in process attach; GTA has not begun its script tick. */
    memcpy(cave,thunk,sizeof thunk);memcpy(site,replacement,sizeof replacement);
    BOOL flushed=FlushInstructionCache(GetCurrentProcess(),cave,sizeof thunk)&&
                 FlushInstructionCache(GetCurrentProcess(),site,sizeof replacement);
    if(!flushed) {memcpy(site,original,sizeof original);memcpy(cave,zeros,sizeof zeros);FlushInstructionCache(GetCurrentProcess(),NULL,0);}
    BOOL site_restored=VirtualProtect(site,sizeof replacement,saved_site,&unused);
    BOOL cave_restored=VirtualProtect(cave,sizeof thunk,saved_cave,&unused);
    if(!flushed) {note("REFUSED: instruction-cache flush failed; original bytes restored.\r\n");return;}
    note("ACTIVE: ScriptHookV fiber pointer now uses the actual Windows TEB (GS:30 -> TEB+20).\r\n");
    if(!site_restored||!cave_restored)note("WARNING: page protection restoration failed.\r\n");
    note("Original ScriptHookV.dll on disk is unchanged.\r\n");
}
BOOL WINAPI DllMain(HINSTANCE instance,DWORD reason,LPVOID reserved) {
    (void)reserved;
    if(reason==DLL_PROCESS_ATTACH) {
        wchar_t path[MAX_PATH];self_module=instance;DisableThreadLibraryCalls(instance);
        if(sibling_path(L"WhiskyFiberFix.log",path))log_file=CreateFileW(path,GENERIC_WRITE,FILE_SHARE_READ,NULL,CREATE_ALWAYS,FILE_ATTRIBUTE_NORMAL,NULL);
        note("WhiskyFiberFix 1.0 (ScriptHookV 3889.0/1158.13)\r\n");install_fix();
        if(log_file!=INVALID_HANDLE_VALUE) {CloseHandle(log_file);log_file=INVALID_HANDLE_VALUE;}
    }
    return TRUE;
}
