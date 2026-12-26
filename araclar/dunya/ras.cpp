// ras: ortografik kart çizici (z-tampon, süper örnekleme). stdin yok; dosya: int W,H,SS,nTex; (w,h,rgba8)*; int nTri; her üçgen: 3*(x,y,z,nx,ny,nz,u,v,ao) + int tex + 3 float renk
// x,y piksel [0,W)x[0,H), z büyük = kameraya yakın. Çıktı float: W*H*(r,g,b,nx,ny,nz,ao,a)
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <algorithm>
using namespace std; typedef unsigned char u8;
struct T{int w,h;vector<u8>d;}; struct V{float x,y,z,nx,ny,nz,u,v,ao;}; struct Tr{V v[3];int t;float c[3];};
static float lin[256];
int main(int c,char**a){FILE*f=fopen(a[1],"rb");int h[4];fread(h,4,4,f);int W=h[0],H=h[1],S=h[2];vector<T>tx(h[3]);for(auto&t:tx){fread(&t.w,4,1,f);fread(&t.h,4,1,f);t.d.resize(4*t.w*t.h);fread(t.d.data(),1,t.d.size(),f);}
 int n;fread(&n,4,1,f);vector<Tr>q(n);fread(q.data(),sizeof(Tr),n,f);fclose(f);for(int i=0;i<256;i++){float x=i/255.f;lin[i]=x<=.04045f?x/12.92f:powf((x+.055f)/1.055f,2.4f);}
 int w=W*S,hh=H*S;vector<float>zb((size_t)w*hh,-1e30f),o((size_t)w*hh*7,0.f);
 #pragma omp parallel
 {
 #pragma omp for schedule(dynamic,1)
 for(int band=0;band<64;band++){int y0=(long)hh*band/64,y1=(long)hh*(band+1)/64;for(auto&t:q){float X[3],Y[3];for(int i=0;i<3;i++){X[i]=t.v[i].x*S;Y[i]=t.v[i].y*S;}float mny=min({Y[0],Y[1],Y[2]}),mxy=max({Y[0],Y[1],Y[2]});if(mxy<y0||mny>y1)continue;float D=(X[1]-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(Y[1]-Y[0]);if(fabsf(D)<1e-9f)continue;
  int a0=max(0,(int)floorf(min({X[0],X[1],X[2]}))),a1=min(w-1,(int)ceilf(max({X[0],X[1],X[2]}))),b0=max(y0,(int)floorf(mny)),b1=min(y1-1,(int)ceilf(mxy));
  for(int y=b0;y<=b1;y++)for(int x=a0;x<=a1;x++){float px=x+.5f,py=y+.5f;float l1=((px-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(py-Y[0]))/D,l2=((X[1]-X[0])*(py-Y[0])-(px-X[0])*(Y[1]-Y[0]))/D,l0=1-l1-l2;if(l0<0||l1<0||l2<0)continue;float z=l0*t.v[0].z+l1*t.v[1].z+l2*t.v[2].z;size_t k=(size_t)y*w+x;if(z<=zb[k])continue;
   float r=t.c[0],g=t.c[1],b=t.c[2];if(t.t>=0){const T&m=tx[t.t];float u=l0*t.v[0].u+l1*t.v[1].u+l2*t.v[2].u,v=l0*t.v[0].v+l1*t.v[1].v+l2*t.v[2].v;int i=((int)floorf(u*m.w)%m.w+m.w)%m.w,j=((int)floorf(v*m.h)%m.h+m.h)%m.h;const u8*p=&m.d[4*(j*m.w+i)];if(p[3]<110)continue;r*=lin[p[0]];g*=lin[p[1]];b*=lin[p[2]];}
   zb[k]=z;float*e=&o[k*7];e[0]=r;e[1]=g;e[2]=b;float N[3];for(int j=0;j<3;j++)N[j]=l0*(&t.v[0].nx)[j]+l1*(&t.v[1].nx)[j]+l2*(&t.v[2].nx)[j];if(N[2]<0){N[0]=-N[0];N[1]=-N[1];N[2]=-N[2];}float L=sqrtf(N[0]*N[0]+N[1]*N[1]+N[2]*N[2])+1e-9f;e[3]=N[0]/L;e[4]=N[1]/L;e[5]=N[2]/L;e[6]=l0*t.v[0].ao+l1*t.v[1].ao+l2*t.v[2].ao;}}}
 }
 vector<float>O((size_t)W*H*8,0.f);
 #pragma omp parallel for
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float*e=&O[((size_t)y*W+x)*8];int m=0;for(int j=0;j<S;j++)for(int i=0;i<S;i++){size_t k=(size_t)(y*S+j)*w+x*S+i;if(zb[k]<-1e29f)continue;m++;for(int q=0;q<7;q++)e[q]+=o[k*7+q];}if(m)for(int q=0;q<7;q++)e[q]/=m;e[7]=(float)m/(S*S);}
 f=fopen(a[2],"wb");fwrite(O.data(),4,O.size(),f);fclose(f);}
