// imita o alocador do Android: bloco grande fica colado numa pagina proibida
#define _GNU_SOURCE
#include <sys/mman.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <errno.h>
extern void*__libc_malloc(size_t);extern void __libc_free(void*);extern void*__libc_realloc(void*,size_t);extern void*__libc_calloc(size_t,size_t);
#define LIM 262144
#define MAG 0x5ca1ab1e77aa55ddULL
typedef struct{uint64_t m;void*b;size_t tot,n;uint64_t m2;uint64_t pad;}H;
static H*cab(void*p){ if(((uintptr_t)p&15)||!p)return 0; H*h=(H*)((char*)p-sizeof(H)); if(((uintptr_t)p&4095)<sizeof(H))return 0; return h->m==MAG&&h->m2==(uint64_t)(uintptr_t)p?h:0;}
static void*g(size_t n){size_t a=(n+15)&~15UL; size_t c=(a+sizeof(H)+4095+4096)&~4095UL; char*b=mmap(0,c+4096,3,MAP_PRIVATE|MAP_ANONYMOUS,-1,0); if(b==MAP_FAILED){errno=ENOMEM;return 0;} mprotect(b+c,4096,0); char*p=b+c-a; if(((uintptr_t)p&4095)<sizeof(H)) p-=64; H*h=(H*)(p-sizeof(H)); h->m=MAG;h->b=b;h->tot=c+4096;h->n=n;h->m2=(uint64_t)(uintptr_t)p; return p;}
void*malloc(size_t n){return n<LIM?__libc_malloc(n):g(n);}
void*calloc(size_t a,size_t b){return a*b<LIM?__libc_calloc(a,b):g(a*b);}
void free(void*p){H*h=cab(p); if(h){void*b=h->b;size_t t=h->tot;h->m=0;munmap(b,t);} else __libc_free(p);}
void*realloc(void*p,size_t n){H*h=cab(p); if(!h&&n<LIM)return __libc_realloc(p,n); if(!p)return malloc(n); extern size_t malloc_usable_size(void*); size_t v=h?h->n:malloc_usable_size(p); void*q=malloc(n); if(!q)return 0; memcpy(q,p,v<n?v:n); free(p); return q;}
