#define _USE_MATH_DEFINES
// ras in.tri out.ppm cell yaws(comma) dist targety fov sunaz sunel cols
// items: u32 floats count, floats (pos3 nrm3 col3 linear). one row per item (or cols items if single yaw)
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <cstring>
#include <cstdint>
#include <algorithm>
#include <string>
using namespace std;
struct V{float x,y,z;V(){x=y=z=0;}V(double a,double b,double c){x=a;y=b;z=c;}};
V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};}V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};}V operator*(V a,float k){return{a.x*k,a.y*k,a.z*k};}
float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}V cr(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}V nm(V a){float l=sqrt(dot(a,a));return a*(1/(l>1e-9f?l:1));}
float film(float x){float a=.22,b=.3,c=.1,d=.2,e=.01,f=.3;auto g=[&](float v){return (v*(a*v+c*b)+d*e)/(v*(a*v+b)+d*f)-e/f;};return g(x*1.6f)/g(6.f);}
float srgb(float x){x=min(1.f,max(0.f,x));return x<=.0031308f?12.92f*x:1.055f*pow(x,1/2.4f)-.055f;}
int main(int c,char**v){
 FILE*f=fopen(v[1],"rb");int N=atoi(v[3]);vector<float>yaws;{char*t=strtok(v[4],",");while(t){yaws.push_back(atof(t));t=strtok(0,",");}}
 float dist=atof(v[5]),ty=atof(v[6]),fov=atof(v[7]),saz=atof(v[8])*M_PI/180,sel=atof(v[9])*M_PI/180;int cols=c>10?atoi(v[10]):0;float ch=c>11?atof(v[11]):0.03f;
 vector<vector<float>>items;uint32_t n;while(fread(&n,4,1,f)==1){vector<float>a(n);if(n&&fread(a.data(),4,n,f)!=n)break;items.push_back(a);}
 int per=yaws.size();int C,R;if(cols){C=cols;R=(items.size()*per+cols-1)/cols;}else{C=per;R=items.size();}
 const int SS=2;int M=N*SS;vector<uint8_t>img((size_t)C*N*R*N*3,90);
 V sun=nm({(float)(sin(saz)*cos(sel)),(float)sin(sel),(float)(cos(saz)*cos(sel))});V sx=nm(cr({0,1,0},sun)),sy=cr(sun,sx);
 const int SM=1024;
 for(size_t it=0;it<items.size();it++)for(int yi=0;yi<per;yi++){
  float yw=yaws[yi]*M_PI/180,cy=cos(yw),s=sin(yw);auto&a=items[it];size_t T=a.size()/27;
  vector<V>P(T*3),Q(T*3);vector<V>K(T*3);V mn{1e9,1e9,1e9},mx{-1e9,-1e9,-1e9};
  for(size_t i=0;i<T*3;i++){float*q=&a[i*9];P[i]={q[0]*cy+q[2]*s,q[1],-q[0]*s+q[2]*cy};Q[i]={q[3]*cy+q[5]*s,q[4],-q[3]*s+q[5]*cy};K[i]={q[6],q[7],q[8]};V u{dot(P[i],sx),dot(P[i],sy),0};mn.x=min(mn.x,u.x);mn.y=min(mn.y,u.y);mx.x=max(mx.x,u.x);mx.y=max(mx.y,u.y);}
  float ss=SM/(max(mx.x-mn.x,mx.y-mn.y)*1.02f+1e-6f);vector<float>sm(SM*SM,-1e9);
  auto tri=[&](V A,V B,V D,int W,int H,auto fn){float ar=(B.x-A.x)*(D.y-A.y)-(D.x-A.x)*(B.y-A.y);if(fabs(ar)<1e-9)return;int x0=max(0,(int)floor(min(A.x,min(B.x,D.x)))),x1=min(W-1,(int)ceil(max(A.x,max(B.x,D.x))));int y0=max(0,(int)floor(min(A.y,min(B.y,D.y)))),y1=min(H-1,(int)ceil(max(A.y,max(B.y,D.y))));
   for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float w1=((px-A.x)*(D.y-A.y)-(D.x-A.x)*(py-A.y))/ar,w2=((B.x-A.x)*(py-A.y)-(px-A.x)*(B.y-A.y))/ar,w0=1-w1-w2;if(w0<-1e-4||w1<-1e-4||w2<-1e-4)continue;fn(x,y,w0,w1,w2,ar);}};
  for(size_t t=0;t<T;t++){V q[3];float z[3];for(int k=0;k<3;k++){V p=P[t*3+k];q[k]={(dot(p,sx)-mn.x)*ss,(dot(p,sy)-mn.y)*ss,0};z[k]=dot(p,sun);}
   tri(q[0],q[1],q[2],SM,SM,[&](int x,int y,float a0,float a1,float a2,float){float d=a0*z[0]+a1*z[1]+a2*z[2];float&o=sm[y*SM+x];if(d>o)o=d;});}
  vector<float>zb(M*M,1e9);vector<V>cb(M*M,V{.15f,.18f,.22f});float foc=1/tan(fov*M_PI/360);V eye{0,ty+ch,dist};V fw=nm(V{0,ty,0}-eye),rt=nm(cr(fw,{0,1,0})),up=cr(rt,fw);
  for(size_t t=0;t<T;t++){V q[3];float iz[3];bool bad=false;for(int k=0;k<3;k++){V r=P[t*3+k]-eye;float d=dot(r,fw);if(d<.05)bad=true;iz[k]=1/d;q[k]={(dot(r,rt)*foc/d*.5f+.5f)*M,(.5f-dot(r,up)*foc/d*.5f)*M,0};}if(bad)continue;
   tri(q[0],q[1],q[2],M,M,[&](int x,int y,float a0,float a1,float a2,float ar){ if(ar<0)return;/*cull*/
    float w=a0*iz[0]+a1*iz[1]+a2*iz[2],d=1/w;float&o=zb[y*M+x];if(d>=o)return;o=d;float b0=a0*iz[0]*d,b1=a1*iz[1]*d,b2=a2*iz[2]*d;
    V p=P[t*3]*b0+P[t*3+1]*b1+P[t*3+2]*b2,nn=nm(Q[t*3]*b0+Q[t*3+1]*b1+Q[t*3+2]*b2);V k=K[t*3]*b0+K[t*3+1]*b1+K[t*3+2]*b2;
    float nl=max(0.f,dot(nn,sun));float lit=0;for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){int u=(dot(p,sx)-mn.x)*ss+i*1.2f,vv=(dot(p,sy)-mn.y)*ss+j*1.2f;if(u<0||vv<0||u>=SM||vv>=SM){lit++;continue;}lit+=dot(p,sun)+.006f+.004f*(1-nl)>=sm[vv*SM+u];}lit/=9;
    float up2=nn.y*.5f+.5f;V am{.36f+.10f*up2,.40f+.14f*up2,.50f+.20f*up2};am=am*.75f;V sl{1.25f,1.17f,1.02f};V L=am+sl*(nl*lit);cb[y*M+x]={k.x*L.x,k.y*L.y*.97f,k.z*L.z*.92f};});}
  int ix=cols?(it*per+yi)%C:yi,iy=cols?(it*per+yi)/C:it;
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){V u{0,0,0};for(int i=0;i<SS;i++)for(int j=0;j<SS;j++){V q=cb[(y*SS+i)*M+x*SS+j];u=u+V{film(q.x),film(q.y),film(q.z)};}u=u*(1.f/(SS*SS));uint8_t*o=&img[(((size_t)iy*N+y)*C*N+ix*N+x)*3];o[0]=srgb(u.x)*255;o[1]=srgb(u.y)*255;o[2]=srgb(u.z)*255;}
 }
 FILE*g=fopen(v[2],"wb");fprintf(g,"P6\n%d %d\n255\n",C*N,R*N);fwrite(img.data(),1,img.size(),g);fclose(g);}
