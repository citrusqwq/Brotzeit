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
int main(){
 FILE* fp=fopen("local/walnut.rgb","wb");
 if(!fp)return 1;
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
  auto p=walnut(double(x)/W,double(y)/H);
  for(double q:{p.r,p.g,p.b})fputc(round(sat(q/255)*255),fp);
 }
 fclose(fp);
}
