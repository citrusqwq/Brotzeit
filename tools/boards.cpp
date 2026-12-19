#include <algorithm>
#include <random>
#include <cstdio>
#include <cmath>
#include <vector>
#include <string>
using namespace std;
struct P {
 double r,g,b;
 P operator+(P x) const {return {r+x.r,g+x.g,b+x.b};}
 P operator*(double k) const {return {r*k,g*k,b*k};}
};
const int W=1536,H=832;
mt19937 gen(34972);
double r(){return gen()/4294967296.;}
double sat(double x){return min(1.,max(0.,x));}
double mix(double x,double y,double t){return x*(1-t)+y*t;}
P mix(P a,P b,double t){t=sat(t);return a*(1-t)+b*t;}
double f(double x){return x*x*(3-2*x);}
double hashxy(int i,int j,int k=1){
 unsigned x=(unsigned)i*0x3c819ab5U+(unsigned)j*0xac58907bU+ k*0x91e10da5U;
 x=(x^(x>>15))*0x7feb352dU;x=(x^(x>>13))*0x846ca68bU;
 return (x^(x>>16))/4294967296.;
}
double n(double x,double y){int i=floor(x),j=floor(y);double a=f(x-i),b=f(y-j);
 return mix(mix(hashxy(i,j),hashxy(i+1,j),a),mix(hashxy(i,j+1),hashxy(i+1,j+1),a),b)-.5;}
double fb(double x,double y,int d=5){double s=0,h=1;for(int i=0;i<d;i++){s+=n(x,y)*h;h*=.57;double a=x*1.871-y*.84;x=0.84*x+y*1.871;y=a;}return s;}
double edge(double x,double y){
 int u=floor(x),v=floor(y);double m=10,h=10;
 for(int i=u-1;i<=u+1;i++)for(int j=v-1;j<=v+1;j++){
  double a=x-i-hashxy(i,j),b=y-j-hashxy(i,j,7);double g=a*a+b*b;
  if(g<m){h=m;m=g;}else if(g<h)h=g;
 }return sqrt(h)-sqrt(m);
}
P walnut(double x,double y){
 // Alternating end-grain plugs cut from differently oriented lengths of timber.
 double u=x*13, v=y*7, i=floor(u),j=floor(v);u-=i;v-=j;
 double a=hashxy(i,j),b=hashxy(i,j,7);
 double p=u-0.5+(a-.5)*3.9, q=v-0.5+(b-.5)*3.9;
 double d=hypot(p,q)+.055*fb(p*2,q*2,3);
 double ring=d*(13+5*a)+.17*fb(p*5,q*5,3);
 double grain=fb(p*62,q*62,3);
 double tone = .90 + .42*a+.20*b + .12*fb(3*p,3*q) +.12*grain
 - .095*pow(.5+.5*cos(ring*6.283),5) +.048*sin(3.1*ring)
 - .20*pow(sat(grain*2.7),4) - .08*(int(i+j)%2);
 if(min({u,1-u,v,1-v})<.004)tone*=.83;
 if(abs(abs(x-.5)-.414)<.0035 ||abs(abs(x-.5)-.424)<.0017)return P{224,173,104}*(.96+.12*grain);
 return P{124,72,48}*tone+P{12,11,9}*(r()-.5);
}
P sea(double x,double y){
 // Resin with a mineral aggregate and two rubberized grips.
 double t=r()-.5;
 P base=P{128,198,181}*(1+.065*t+.038*fb(x*9,y*4));
 for(int k: {100,220,430}){
  double a=x*k,b=y*k*.54;
  int i=floor(a),j=floor(b);
  double u=a-i-.2-.60*hashxy(i,j),v=b-j-.2-.6*hashxy(i,j,2);
  double d=hypot(u,v*1.25);
  double rad=.155*(.56+.76*hashxy(i,j,3))*(1+.23*sin(atan2(u,v)*3));
  if(d<rad && hashxy(i,j,5)>.48)base=mix(base,hashxy(i,j,6)>.4?P{239,235,192}:P{25,88,101},sat((rad-d)*1950/k)*.88);
 }
 if(x<.052 ||x>.948)base=P{16,90,93}*(1+.112*t);
 if(abs(abs(x-.5)-.445)<.0035)base=P{232,227,186};
 return base;
}
P onyx(double x,double y){
 double s=x*7,t=y*3.8,h=fb(s,t,6);
 double line=edge(s*.58+h*.23,t*.53+.32*fb(t,s,4));
 double shade=.84+.25*h+.19*fb(6*s,6*t,4)+.09*(r()-.5);
 double k=exp(-line*100)*(.55+.55*h);
 return mix(P{56,68,79}*shade,P{211,191,146},k);
}
int main(){
 int mode=0;
 for(auto name:{"walnut","mint","onyx"}){
 FILE* fp=fopen(("local/"+string(name)+".rgb").c_str(),"wb");
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
  double u=double(x)/W,v=double(y)/H;
  auto p=mode==0?walnut(u,v):mode==1?sea(u,v):onyx(u,v);
  for(double q:{p.r,p.g,p.b})fputc(round(sat(q/255)*255),fp);
 }
 fclose(fp);mode++;
 }
}

