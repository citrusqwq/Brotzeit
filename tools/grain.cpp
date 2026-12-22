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
const int W=1024;
P im[W][W];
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
void save(string path){
 FILE* fp=fopen(("local/"+path+".rgb").c_str(),"wb");
 for(auto &row:im)for(auto &p:row)for(double q:{p.r,p.g,p.b})fputc(round(sat(q/255)*255),fp);
 fclose(fp);
}
void base(int type){
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){
  double u=x/1024.,v=y/1024.,g=r()-.5;
  double fl=fb(u*8,v*8),grain=fb(u*115,v*115,4),p=fb(u*42,v*42,4);
  P c;
  if(type==0){
   int strip=y/128;
   double warp=y+10*fb(u*1.7,y/230.,3)+1.4*fb(x/130.,y/90.,3);
   double a=fb(x/150.,warp/14.,4), b=n(x/32.,warp*.46),line=sin(1.05*warp+8*a);
   double f=.48+.34*a+.14*b+.14*g+.15*grain+.2*(hashxy(strip,6)-.5)+.055*line;
   c=mix({123,74,45},{235,196,141},f);
   if(y%128==0)c=c*.74;
   if(y%128==1)c=c*1.06;
  }else if(type==1){
   c=mix({30,43,48},{70,91,92},.42+.3*fl+.08*p+.08*grain+.14*g);
   c=c*(1+0.12*exp(-abs(fl-.23)*48));
  }else if(type==2||type==3){
   double q=u+.014*fb(16*u,16*v)+.002*grain, z=v+.014*fb(13*v,20*u)+.002*p;
   double crack=edge(q*18,z*13);
   double rim=edge(q*65,z*45);
   double b=.50+.56*fl+.34*p+.27*grain+.21*g;
   c=mix({83,29,9},{231,146,61},b);
   double white=(type==2?.59:.2)+.98*fb(5*q,10*z)+.35*p+.32*grain+.26*g;
   c=mix(c,{244,222,186},(white-.36)*1.48);
   c=c*(1.-sat((.06-crack)*24)*sat(.58+fl*.85+grain*.58)*.78-.36*exp(-rim*34)+.10*exp(-abs(crack-.074)*41));
  }else if(type==4||type==5){
   c=mix({191,140,80},{255,236,198},.70+.25*fl+.26*p+.26*grain+.21*g);
  }else if(type==6){
   c=mix({20,55,11},{119,157,31},.41+0.32*fl+.29*p+.11*g+.43*fb(x*.008,y*.093,3));
  }else if(type==7){
   double X=u-.5,Y=v-.5,t=atan2(Y,X)+.37,d=hypot(X,Y);
   c=mix({168,193,101},{234,242,194},.75-.32*fl+.12*g+.20*p);
   c=mix(c,{101,148,49},(d-.285)*8.5+p*.25);
   c=mix(c,{32,83,16},(d-.403)*34.);
   double k=abs(sin(t*1.5));
   if(d<.238-.094*k)c=mix(c,{157,193,85},.45+.25*grain);
  }else if(type==8){
   double X=u-.50,Y=v-.5,d=hypot(X,Y);
   c=mix({185,127,83},{249,218,162},.62+.31*fl+.21*grain+g*.12+.1*sin(d*230+fl*8));
   if(d<.123+.003*p)c=mix({14,17,21},{89,82,85},.35+fl*.25+p*.5+g*.17);
  }else if(type==9){c=mix({203,156,15},{254,234,86},.68+.21*grain+.45*g);}
  else{c=mix({227,226,217},{252,254,250},.55+.45*g);}
  im[y][x]=c;
 }
}
void pores(int kind){
 int count=kind==1?68000:(kind==2?82000:46000);
 for(int i=0;i<count;i++){
  double x=r()*W,y=r()*W,t=r(),ang=r()*6.283;
  double a=.45+1.6*r()+(kind==2?2.45:kind==1?5.:11.)*pow(t,17);
  if(kind==0 && i<100)a=7+r()*16;
  double b=a*(.36+.63*r()),c=cos(ang),s=sin(ang);
  int L=int(1.6*a+2);
  for(int j=max(0,int(y)-L);j<=min(W-1,int(y)+L);j++)for(int k=max(0,int(x)-L);k<=min(W-1,int(x)+L);k++){
   double u=(k+.5-x),v=j+.5-y,X=(u*c-v*s)/a,Y=(u*s+v*c)/b;
   double d=sqrt(X*X+Y*Y);
   if(d>1.45)continue;
   d+=.2*n(k/2.,j/2.)+.15*n(k/6.,j/6.);
   double shade=.46+(.29*v/a+.18*u/a);
   P& p=im[j][k];
   if(d<=1)p=mix(p,kind==2?P{141,81,2}:P{75,33,12},sat((1-d)*4.)*sat(shade*(.73+.049*a)+.14*r()));
   else p=p*(1+.18*exp(-(d-1)*7)*sat(.46+v/a+u/a));
  }
 }
}
// The Baumkuchen face is an unwrapped annulus. U goes from the hollow
// centre to the glaze, V travels around the spit.
void pastry(int kind){
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){
  double u=x/1024.,v=y/1024.,grain=r()-.5;
  double a=fb(x/90.,y/65.),b=fb(x/16.,y/11.,4),c=n(x/2.,y/2.);
  P p;
  if(kind==0){
   double flow=fb(x/10.+a*1.3,y/170.);
   p=P{77,39,26}*(1+.17*a+.14*flow+.085*b+.082*grain);
  }else if(kind==1){
   double band=13*u+.19*a+.058*b+.03*c+.08*sin(v*31+u*7);
   double browning=exp(-pow((band-floor(band)-.52)/.13,2));
   p=mix(P{247,197,111},P{153,75,27},browning*.88+.14*a+.14*b);
   p=p*(1+.055*c+.075*grain+.05*b);
  }else if(kind==2){
   double white=sat((.267-abs(v-.5)+.13*a+.056*b+.029*grain)*23);
   P butter=mix(P{112,51,14},P{236,154,65},.6+.58*a+.24*b);
   P sugar=P{247,240,229}*(.94+.109*a+.122*b+.126*c+.19*grain);
   p=mix(butter,sugar,white)*(1+.09*c+.09*grain);
  }else{
   p=P{239,201,141}*(1+.15*a+.135*b+.094*c+.142*grain);
  }
  im[y][x]=p;
 }
}
void fruit(){
 // Irregular cut raisins, almonds, candied citron and orange peel.
 P tones[]={{59,26,17},{98,42,19},{152,75,25},{240,129,19},{213,173,63},{255,236,190}};
 for(int i=0;i<470;i++){
  int kind=i<160?int(r()*2.38):3+int(r()*3);
  double x=r()*W,y=r()*W,a=(kind<3?16+20*r():5+16*r());
  double b=a*(.38+.59*r()),ang=r()*6.283,C=cos(ang),S=sin(ang);
  int L=int(a*1.55);
  for(int j=max(0,int(y)-L);j<=min(W-1,int(y)+L);j++)for(int k=max(0,int(x)-L);k<=min(W-1,int(x)+L);k++){
   double u=k-x,v=j-y,X=(u*C-v*S)/a,Y=(u*S+v*C)/b;
   double d=sqrt(X*X+Y*Y)+.26*fb(k/12.,j/15.,3)+.09*n(k/2.,j/2.);
   if(d>1.3)continue;
   double fleck=fb(k/6.,j/5.,3);
   P p=tones[kind]*(1+.38*fleck+.22*(r()-.5)-.28*sat((d-.7)*4));
   if(kind<3)p=mix(p,P{215,120,49},sat(.6*fleck+.18-.28*d));
   auto &base=im[j][k];
   base=mix(base*(1-.18*sat((1.3-d)*4)),p,(1.06-d)*9);
  }
 }
}
// Special deliveries. Coordinates follow bakery.gd's cylindrical UVs.
void supplies(int kind){
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){
  double u=x/double(W),v=y/double(W),a=u-.5,b=v-.5;
  double cloud=fb(u*9,v*16),g=r()-.5,m=fb(u*120,v*185,3);
  P p;
  if(kind==0){
   // Kiln mottling, sand, clay pores and fine lengthwise extrusion marks.
   double streak=fb(u*5,v*315,3);
   p=mix({139,49,26},{237,128,73},.58+.46*cloud+.25*m+.19*streak+.25*g);
   double pit=fb(u*72,v*112,3)+.36*m+.15*g;
   p=p*(1-.46*sat((pit-.4)*6)+.36*sat((-pit-.51)*8));
  }else if(kind==1){
   double crease=fb(4*u,140*v+cloud,3);
   p=mix({147,43,20},{236,109,66},.6+.27*cloud+.16*crease+.1*m+.055*g);
   p=p*(1-.13*exp(-abs(b-.31)*200)-.12*pow(abs(a)*2,10));
  }else if(kind==2){
   double X=a+.006*cloud,Y=b+.004*m;
   double d=hypot(X,Y);
   double eye=hypot((abs(X)-.16)/.06,(Y+.108)/.088);
   double grin=hypot(max(0.,abs(X)-.244),Y-.228+2.42*pow(min(abs(X),.244),2));
   double border=min((.477-d)*51,min((eye-1)*15,(grin-.041)*96));
   p=mix({157,48,41},{255,175,160},sat(.5+border));
   p=p*(1+.085*cloud+.1*m+.11*g);
   p=mix(p,{255,229,199},.52*sat((m+.15*g-.37)*6));
  }else{
   // A cream swirl in a translucent sea-glass green bar.
   double z=kind==3?sin(6.283*b):-2*b;
   double vein=z+.42+.12*sin(7*u)+.14*cloud;
   p=mix({44,177,163},{161,237,214},.49+.32*z+.18*cloud+.05*m);
   p=mix(p,{254,249,217},.85*sat((.18-abs(vein))*17));
   if(kind==3 && abs(b)<.145){
    // Debossed oval maker's mark on the top of the bar.
    auto stamp=[](double A,double B){
     double shape=abs(hypot(A/.281,B/.09)-1)-.028;
     int letter=int(floor(A/.092+2.5));
     if(letter>=0 && letter<5){
      int bars[]={0x6d,0x79,0x09,0x71,0x79}; // S E I F E
      double X=(A-(letter-2)*.092)/.030,Y=B/.046;
      double h=max(0.,abs(X)-.86),w=max(0.,abs(Y)-.5);
      double seg[]={hypot(h,Y+1),hypot(X-1,max(0.,abs(Y+.5)-.5)),
       hypot(X-1,max(0.,abs(Y-.5)-.5)),hypot(h,Y-1),
       hypot(X+1,max(0.,abs(Y-.5)-.5)),hypot(X+1,max(0.,abs(Y+.5)-.5)),hypot(h,Y)};
      for(int i=0;i<7;i++)if(bars[letter]&(1<<i))shape=min(shape,seg[i]-.16);
      if(letter==2)shape=min(shape,hypot(X,w)-.16);
     }
     return sat(.5-shape*15);
    };
    p=p*(1-.30*stamp(a,b)+.19*stamp(a-.003,b-.004));
   }
  }
  im[y][x]=p;
 }
}
int main(int argc,char **argv){
 if(argc==2 && string(argv[1])=="supplies"){
  vector<string> names={"ton","darm","gesicht","seife","minze"};
  for(int i=0;i<5;i++){supplies(i);save(names[i]);}
  return 0;
 }
 if(argc==2 && string(argv[1])=="cakes"){
  vector<string> names={"kuvertuere","ringe","zucker","stollen"};
  for(int i=0;i<4;i++){
   pastry(i);
   if(i==1||i==3)pores(1);
   if(i==3)fruit();
   save(names[i]);
  }
  return 0;
 }
 vector<string> names={"maple","slate","flour","toast","open","fine","skin","gurke","graphite","sponge","plain"};
 for(int i=0;i<(int)names.size();i++){
  base(i);
  if(i==4||i==5||i==9)pores(i==4?0:i==5?1:2);
  save(names[i]);
 }
}
