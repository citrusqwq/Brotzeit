// Original Brotzeit scores. Run from the repository root with a C++17 compiler.
// The two WAVs contain music only. In-game actions trigger the other sounds.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdint>
#include <vector>
#include <random>
#include <string>
#include <fstream>
#include <iostream>
using namespace std;
constexpr int R=44100;
constexpr double tau=6.283185307179586;
double beat=.68;
int frame(double s){return int(round(s*R));}
double hz(double midi){return 440*exp2((midi-69)/12);}
mt19937 gen(1962);
double rnd(){return double(gen())/4294967296.;}
double noise(){return 2*rnd()-1;}
double sat(double a){return clamp(a,0.,1.);}
double smooth(double a){a=sat(a);return a*a*(3-2*a);}
struct Sample{float l=0,r=0;void add(double a,double b){l+=a;r+=b;}};
using Mix=vector<Sample>;
Mix mix,sendbus;
void reset(double duration){mix=Mix(frame(duration));sendbus=mix;}
template<class F> void note(double start,double duration,double level,double pan,double room,F fun){
  double gl=level*sqrt((1-pan)*.5),gr=level*sqrt((1+pan)*.5);
  int pos=frame(start),len=min(frame(duration),int(mix.size())-pos);
  for(int i=0;i<len;i++){
    double x=fun(i/double(R)); int j=i+pos; if(j<0)continue;
    mix[j].add(x*gl,x*gr);
    if(room>0)sendbus[j].add(x*room*gl,x*room*gr);
  }
}
double env(double t,double a,double d,double r){return smooth(t/a)*smooth((d-t)/r);}
struct LP{double x=0;double go(double v,double k){return x+=k*(v-x);}};
struct Band{LP a,b;double go(double v,double lo,double hi){return b.go(v,hi)-a.go(v,lo);}};
void room(double rt,double wet){
  // Eight diffusely coupled delays, stereo pre-delay, HF loss.
  int d[]={1361,1597,1867,1999,2237,2521,2699,3041};
  double line[8][3120]={},prev[8]={},gain[8],x[8];
  for(int k=0;k<8;k++)gain[k]=pow(.001,d[k]/(R*rt));
  for(int i=0;i<(int)mix.size();i++){
    auto tap=[&](int n){return i>=n?sendbus[i-n]:Sample{};};
    Sample a=tap(947),b=tap(1477),c=tap(2131),e=tap(3257);
    double L=a.l+.37*b.r+.22*c.l-.13*e.r,H=a.r+.31*b.l+.24*c.r-.15*e.l;
    double sum=0;
    for(int k=0;k<8;k++){double v=line[k][i%d[k]];x[k]=prev[k]+.42*(v-prev[k]);prev[k]=x[k];sum+=x[k];}
    for(int k=0;k<8;k++)line[k][i%d[k]]=gain[k]*(x[k]-.25*sum)+(k%2?H:L)*((k==2||k==5||k==6||k==7)?-.5:.5);
    mix[i].add(wet*(.27*b.r+.19*c.l+.15*e.r+.42*(x[0]+x[3]-x[4]+x[6])),wet*(.21*b.l+.24*c.r+.13*e.l+.42*(x[1]-x[2]+x[5]+x[7])));
  }
}
void bass(double q,double key,double amp,double len,bool shortBow=false){
  double f=hz(key),D=len*beat+.075,phase=0; Band scratch;
  note(q*beat,D,amp,-.055,.16,[&](double t){
    phase+=tau*f/R*(1+.029*exp(-52*t)+.002*sin(27*t));
    double string=sin(phase)+.63*sin(2*phase+.3)*exp(-2.2*t)+.33*sin(3*phase+.67)*exp(-4*t)+.19*sin(4*phase)*exp(-6*t);
    double finger=exp(-19*t)*(.105*sin(6*phase)+.18*sin(5*phase)+.24*scratch.go(noise(),.012,.23));
    return env(t,.007,D,.084)*(string*exp(-(shortBow?6.6:3.1)*t)+finger);
  });
}
void pluck(double q,double key,double amp,double pan,double decay=1){
  double f=hz(key),p=0,D=.85*decay;Band bite;
  note(q*beat,D,amp,pan,.51,[&](double t){
    p+=tau*f/R*(1+.016*exp(-62*t));
    double y=sin(p)+.52*sin(2.002*p+.02)*exp(-4*t)+.26*sin(3.008*p+.12)*exp(-5*t)+.21*sin(4.012*p+.3)*exp(-14*t)+.14*sin(6.014*p)*exp(-21*t);
    return env(t,.0025,D,.055)*(y*exp(-9.8*t/decay)+.24*bite.go(noise(),.05,.44)*exp(-58*t));
  });
}
void keys(double q,double key,double amp,double pan,double decay=1,bool felt=true){
  // Unison beating, stretched partials and a small hammer transient.
  double f=hz(key),D=3.0*decay; Band hit;
  note(q*beat,D,amp,pan,felt?.62:.35,[&](double t){
    double p=tau*t*f,u=t/decay;
    double c=sin(p+.1)+.46*sin(2.001*p+.4)*exp(-1.9*u)+.14*sin(3.004*p)*exp(-3.9*u);
    if(felt)c=.72*c+.29*sin(p*1.0017)+.21*sin(3.006*p+.35)*exp(-2.4*u)+.12*sin(5.021*p)*exp(-5.4*u)+.063*sin(7.044*p+.2)*exp(-9*u);
    else c=sin(p+.46*exp(-6*u)*sin(2.002*p))+.105*sin(2*p+.5)+.07*sin(5.994*p)*exp(-4*u);
    return env(t,.004,D,.12)*((.62*exp(-2.95*u)+.38*exp(-1.08*u))*c+.115*hit.go(noise(),.05,.26)*exp(-63*t));
  });
}
void mallet(double q,double key,double amp,double pan,double len=1.){
  double f=hz(key),D=len*2.35;Band hit;
  note(q*beat,D,amp,pan,.69,[&](double t){
    double p=tau*f*t,u=t/len;
    return env(t,.002,D,.12)*((1+.071*sin(tau*4.2*t))*exp(-2.33*u)*sin(p+.003*sin(29*t))+.24*sin(4.009*p)*exp(-9*u)+.108*sin(9.37*p)*exp(-24*u)+.2*hit.go(noise(),.09,.49)*exp(-66*t));
  });
}
void strings(double q,double length,double key,double amp,double pan,double attack,double endPitch=0,bool trem=false){
 double D=length*beat;
 for(int k=-1;k<=1;k++){
   double f=hz(key+.069*k+.021*noise()),phase=rnd()*tau,vib=rnd()*tau,rate=4.2+rnd(),detune=rnd()*tau;
   Band bow;
   note(q*beat+.012*rnd(),D,amp*.47,pan+.19*k,.8,[&](double t){
     double u=t/D;
     phase+=tau*f/R*(1+.0035*sin(tau*rate*t+vib)+.0018*sin(7*t+detune))*exp2(endPitch*smooth((u-.15)/.85)/12.);
     double x=sin(phase)+.59*sin(2*phase+.3)+.33*sin(3*phase+.17)+.25*sin(4*phase+.81)+.145*sin(5*phase)+.13*sin(6*phase+.7)+.083*sin(8*phase+.5)+.061*sin(9*phase);
     double sw=trem?.72+.28*sin(tau*t*4/beat+vib*.24):1.+.069*sin(t*9+vib);
     return sw*env(t,attack,D,min(.55,D*.32))*(x+.085*bow.go(noise(),.09,.33));
   });
 }
}
void reed(double q,double key,double len,double amp,double pan,double scoop=-.32){
 double D=beat*len+.046,f=hz(key),p=0; Band breath;
 note(q*beat,D,amp,pan,.54,[&](double t){
   p+=tau*f/R*exp2((scoop*exp(-24*t)+.083*sin(30*t)*smooth(t/.21))/12);
   double x=sin(p)+.15*sin(2*p+.54)+.36*sin(3*p+.28)+.11*sin(5*p+.86)+.05*sin(7*p+.33);
   return env(t,.045,D,.058)*(.87+.13*exp(-6*t))*(x+.045*breath.go(noise(),.05,.24));
 });
}
void thud(double q,double amp,bool longtail=false){
 double D=longtail?2.:.38;Band n;
 note(q*beat,D,amp,0,longtail?.47:.09,[&](double t){
   double p=tau*((longtail?42:56)*t+1.24*(1-exp(-46*t)));
   return env(t,.002,D,.08)*(sin(p)+.35*sin(2*p)*exp(-10*t)+.65*n.go(noise(),.006,.082)*exp(-30*t))*exp(-(longtail?2.9:12.5)*t);
 });
}
void clocktick(double q,double amp,double pan,bool hi){
 double f=hi?1662:1067; Band n;
 note(q*beat,.105,amp,pan,.45,[&](double t){
   double p=tau*f*t;
   return env(t,.0009,.105,.05)*(.55*n.go(noise(),.18,.82)*exp(-140*t)+(.62*sin(p)+.27*sin(p*2.61)+.18*sin(p*3.47))*exp(-86*t));
 });
}
void brush(double q,double amp,double pan,double duration,double low=.32,double high=.91,bool reverse=false){
 Band b;
 note(q*beat,duration,amp,pan,.28,[&](double t){
   double u=reverse?1.-t/duration:t/duration;
   return b.go(noise(),low,high)*smooth(u*80)*exp(-5*u)*env(t,.003,duration,.027);
 });
}
void swish(double q,double len,double amp,double pan){
 Band b,c;
 double D=len*beat;
 note(q*beat,D,amp,pan,.77,[&](double t){
  double u=t/D;
  return env(t,.9*D,D,.18)*(b.go(noise(),.01,.04+.18*u*u)+.45*c.go(noise(),.18,.82)*u)*(.44+.56*u);
 });
}


void fold_tail(double seconds){
 // Fold the decay of the last chord into the first beat to loop sample-accurately.
 for(int i=frame(seconds);i<(int)mix.size();i++){
    mix[i-frame(seconds)].add(mix[i].l,mix[i].r);
 }
 mix.resize(frame(seconds));
}

// Der letzte Schnitt. D minor, 88.24 bpm. Turn the four-note
// chromatic cell A-Bb-A-F into a question that never gets its cadence.
void nocturne(){
  beat=.68;reset(80*beat+6);
  thud(0,.37,true);
  keys(.015,38,.44,-.06,1.43);
  keys(.046,45,.21,.23,1.2);
  mallet(.105,81,.088,.26,1.25);
  strings(0,8.55,50,.086,-.27,.53);
  strings(.32,7.88,57,.047,.36,1.1);
  strings(1,3.8,65,.036,-.32,1.9);
  keys(1.48,69,.187,-.23,1.25);
  keys(2.57,70,.15,.07,1.1);
  keys(2.98,69,.14,-.095,.9);
  keys(3.55,65,.105,.15,1.3);
  mallet(4.09,76,.104,.38,1.35);
  swish(5.3,2.77,.16,-.16);
  for(int j=0;j<39;j++){
    if(j==6||j==7||j==22||j==23||j==31)continue;
    clocktick(j+.009,j<6?.088:.062,j%2?-.37:.39,j%2);
  }
  bass(4.02,38,.30,.68); bass(5.56,45,.18,.39,true);
  bass(6.03,39,.235,.45);bass(7.5,37,.21,.36);
  reed(6.52,49,.55,.093,.23,-.7);
  for(int bar=0;bar<7;bar++){
    double q=8+4*bar;
    int root[]={38,37,36,35,34,32,33};
    int fifth[]={45,45,45,43,41,39,40};
    int chord[][3]={{53,57,62},{52,57,61},{53,57,60},{50,55,59},{50,53,57},{50,53,56},{49,52,55}};
    int *h=chord[bar];
    bass(q,root[bar],.345,1.15);
    bass(q+1.55,fifth[bar],.17,.38,true);
    bass(q+2,root[bar]+12,.175,.44,true);
    bass(q+3.53,bar==6?37:root[bar]-(bar==4?1:0),.164,.42,true);
    if(bar%2==0)thud(q,.16);
    for(int k=0;k<3;k++){
      pluck(q+.547+.014*k,h[k],.118-.009*k,-.31+.25*k);
      if(bar!=3)pluck(q+2.55+.012*k,h[k],.096-.012*k,-.25+.32*k,.78);
      if(bar>=2)strings(q-.07,4.29,h[k]+(k==2?12:0),.037+.003*bar,.42-.42*k,.62,0,bar>=5);
    }
    if(bar==3)swish(q+2,2.12,.13,-.42);
  }
  auto call=[](double q,double v,int shift){
    reed(q,57+shift,.83,v,.18,-.42);
    reed(q+1.09,58+shift,.31,v*.8,.18);
    reed(q+1.55,57+shift,.48,v*.82,.18);
    reed(q+2.51,53+shift,.55,v*.88,.18);
    reed(q+3,52+shift,1.04,v*.82,.18,-.22);
    keys(q+.012,69+shift,v*.83,-.17);
    keys(q+1.09,70+shift,v*.69,-.22);
    keys(q+1.56,69+shift,v*.61,-.16);
    keys(q+2.51,65+shift,v*.63,-.18);
    mallet(q+3.012,76+shift,v*.49,.32);
  };
  call(9,.165,0);
  pluck(14,61,.132,.38);pluck(14.5,64,.123,.36);pluck(15,69,.129,.44);
  pluck(15.53,73,.106,.5);
  call(17,.169,0);
  reed(22,55,.52,.138,-.25);reed(22.54,59,.34,.12,-.24);
  mallet(23.05,77,.105,-.23);mallet(23.56,76,.084,-.23);
  thud(24,.265,true);
  for(auto a:vector<array<double,3>>{{24,74,1.08},{25.52,72,.55},{26,70,.9},{27.5,69,.42},{28,68,1.7},{30,65,.39},{30.55,62,.51},{31.54,68,.4},{32,69,2.5}}){
    keys(a[0],a[1],.174,.21,1.15);
    reed(a[0]+.018,a[1]-12,a[2],.109,-.27);
  }
  strings(28,4.2,74,.063,.17,.7);strings(32,5.25,70,.073,-.23,1.8,-1.);
  for(int i=0;i<8;i++){
    pluck(32.01+i*.5, (i%2?64:61)+((i%4==2)?3:0),.077+i*.005,i%2?-.38:.38,.67);
  }
  swish(34,5.85,.19,.3);
  thud(36,.31,true);
  bass(36,33,.395,2.);
  keys(36,45,.248,-.17);mallet(36.03,81,.11,.44);
  strings(35.9,5.45,45,.108,-.13,.37,0,true);
  strings(35.95,5.7,55,.059,.37,1.45,.38,true);
  strings(36.2,5.05,61,.081,-.36,1.25,1.34,true);
  strings(36.35,5.3,76,.05,.22,1.73,2.5);
  strings(36.5,5.,69,.063,-.11,2.1,1.3,true);
  for(int i=0;i<13;i++){
    double t=i<5?36+i*.5:38.5+(i-5)*.226;
    pluck(t, i%2?58:57,.092+.007*i,i%2?-.18:.16,.65);
    if(i>4)clocktick(t,.05,0,i%2);
  }
  swish(37.8,2.68,.22,-.28);
  // A false alarm at bar 11, then a quieter variation of the investigation.
  thud(40,.26,true);
  keys(40.03,34,.34,-.16,1.36);
  mallet(40.12,77,.105,.23,1.62);
  strings(40,8.2,53,.052,-.32,.81);
  strings(40.12,4.03,62,.056,.38,.77);
  strings(44,4.12,61,.05,.38,.55);
  for(int j=41;j<80;j++){
    if(j==47||j==55||j==71)continue;
    clocktick(j+.009,j<48?.08:.06,j%2?-.37:.39,j%2);
  }
  reed(42.51,53,.52,.11,.21);
  reed(43.06,50,.72,.125,.21);
  bass(44,33,.32,1.5);
  keys(44.55,64,.125,-.26);keys(45.06,65,.108,.13);
  mallet(46,73,.093,.26,1.12);
  swish(46,2.1,.115,-.25);
  int roots[]={38,36,35,34,31,34,33,33};
  int tones[][3]={{53,57,62},{52,55,60},{50,55,59},{50,53,58},
                  {50,55,58},{53,57,62},{49,52,55},{49,55,58}};
  for(int j=0;j<8;j++){
    double q=48+j*4;
    bass(q,roots[j],.31,1.28);
    if(j!=7){
      bass(q+1.55,roots[j]+7,.164,.5,true);
      bass(q+2.55,roots[j]+12,.166,.51,true);
    }
    for(int k=0;k<3;k++){
      pluck(q+.55+.016*k,tones[j][k],.115-.009*k,-.33+.31*k);
      if(j<7)pluck(q+3.03+.013*k,tones[j][2-k],.078-.01*k,.33-.29*k);
      if(j>=3)strings(q,4.18,tones[j][k],.044,.4-.4*k,.85);
    }
  }
  call(49,.146,0);
  for(auto a:vector<array<double,3>>{{54,67,.63},{54.54,64,.54},{55.1,60,.75},
       {56.02,62,1.1},{57.52,67,.5},{58.1,71,.49},{59.05,69,.65},
       {60.03,70,1.18},{62,69,.63},{62.58,65,.46},{63.14,62,.69}}){
    keys(a[0],a[1],.142,-.18,.92);
    reed(a[0]+.01,a[1]-12,a[2],.109,.25);
  }
  call(65,.14,-2);
  mallet(70,77,.085,.29);mallet(70.55,76,.073,.3);
  keys(72,57,.2,-.18,1.25);
  strings(72,7.99,64,.048,-.22,1.,1.);
  strings(73,6.99,70,.049,.18,2.1,-.8,true);
  for(int i=0;i<6;i++)pluck(72.5+i*.5,i%2?61:64,.08+.009*i,i%2?.28:-.3);
  keys(76.55,69,.15,-.23);keys(77.57,70,.11,.17);
  mallet(78.05,69,.089,.29);
  swish(78,2.05,.14,-.2);
  room(2.64,.73);
  fold_tail(80*beat);
}
void cafe(){
 // Keep the approved take's microtiming independent of edits to the menu.
 gen.seed(1962);
 gen.discard(19717289);
 beat=.625;reset(46);
 // A' is deliberately sparse so the player can hear the cutting rhythm.
 int chords[16][4]={
  {53,57,60,64},{55,58,61,64},{53,57,60,62},{52,55,59,64},
  {50,53,57,60},{50,53,55,58},{48,52,55,57},{49,55,58,64},
  {53,57,60,64},{52,55,58,61},{53,57,60,62},{50,53,55,59},
  {53,57,60,62},{52,55,58,62},{53,57,59,64},{52,55,58,61}};
 int root[16]={38,37,36,35,34,39,41,33,38,37,36,35,34,33,38,33};
 int walk[16]={45,45,41,43,41,46,48,40,45,45,41,43,41,40,45,40};
 int passing[16]={38,37,36,33,38,40,34,37,38,37,36,35,34,37,35,37};
 for(int b=0;b<16;b++){
   double q=b*4;
   auto keychord=[&](double t,double a,double l){
     for(int k=0;k<4;k++)keys(t+k*.014+.005*noise(),chords[b][k],a*(.96+.12*noise()),-.28+.15*k,l,false);
   };
   bass(q,root[b],.289,1.55);
   bass(q+2.01,walk[b],.204,.81);
   if(b%4!=0)bass(q+3.57,passing[b],.15,.42,true);
   keychord(q+((b%2)?.578:.018),.082,1.03);
   keychord(q+((b%3)?2.58:1.6),.062,.61);
   if(b%4==2)keychord(q+3.59,.042,.47);
   thud(q+.002,.124);
   if(b%4!=3)thud(q+2,.089);
   for(int i=0;i<4;i++){
     double t=q+i+.01+.008*noise();
     brush(t,.042+.008*noise(),-.32,.145);
     if(i%2==1){
       brush(t+.006,.081,.26,.23,.074,.59);
       brush(t+.145,.031,.18,.23,.04,.55,true);
       if(b%4!=3)brush(t+.59,.04,-.37,.11);
       if((b+i)%3!=0)clocktick(t+.014,.049,.15,false);
     }
   }
   if((b==6)||(b==14))brush(q+2,.058,.4,1.23,.12,.65,true);
 }
 auto theme=[](double q,double v){
   for(auto n:vector<array<double,3>>{{0,69,1.},{1.09,70,.45},{1.58,69,.64},{2.54,65,.56},{3.04,64,1.},{5.6,61,.53},{6,64,.62},{6.58,67,.63},{7.59,64,.44},{8,65,1.15}}){
     mallet(q+n[0],n[1],v*(.85+.11*noise()),.23,n[2]);
   }
 };
 theme(.55,.142);
 for(auto n:vector<array<double,2>>{{10.54,57},{11.03,60},{11.59,64},{12.08,67},{14.59,65},{15.06,62}})pluck(n[0],n[1],.079,-.34,1.18);
 for(auto n:vector<array<double,2>>{{17.57,65},{18,69},{19.02,72},{20.56,70},{22.05,67},{22.57,65},{24.02,64},{25.58,60},{26.05,57},{28.54,58},{29.0,61},{30.57,64},{31.08,67}}){
    keys(n[0],n[1],.092,.27,.68,false);
    if(n[0]==19.02||n[0]==24.02||n[0]==30.57)mallet(n[0]+.01,n[1]+12,.042,-.26);
 }
 theme(32.56,.116);
 for(auto n:vector<array<double,2>>{{42.,65},{42.58,64},{43.02,60},{44.56,59},{45.08,62},{46.58,65},{48,69},{49.54,65},{50.05,62},{52.57,64},{54,61},{54.6,57},{56,62}}){
    keys(n[0]+.01,n[1],.082,.14,.71,false);
    pluck(n[0],n[1]-12,.059,-.39,1.35);
 }
 mallet(58.56,69,.085,.3,.76);mallet(59.04,74,.091,.2,1.13);
 mallet(61.57,73,.07,.07,.52);mallet(62,70,.087,.22,.85);
 room(1.54,.59);
 fold_tail(64*beat);
}

double rms(const Mix& m){
 double sum=0;for(auto x:m)sum+=x.l*x.l+x.r*x.r;return sqrt(sum/(2*m.size()));
}
void master(double level){
 double ratio=level/rms(mix);LP l,r;
 // Warm the high-pass filter across the loop boundary.
 for(int i=int(mix.size())-4096;i<int(mix.size());i++){
   l.go(mix[i].l,.0034);r.go(mix[i].r,.0034);
 }
 for(auto& x:mix){
   double L=x.l-l.go(x.l,.0034),H=x.r-r.go(x.r,.0034);
   x.l=.91*tanh(L*ratio/.91);x.r=.91*tanh(H*ratio/.91);
 }
}
void save(string name){
 ofstream out("Spiel/audio/"+name+".wav",ios::binary);
 out.exceptions(ios::failbit|ios::badbit);
 auto wr=[&](uint32_t x,int n=4){out.write((char*)&x,n);};
 out<<"RIFF";wr(36+4*mix.size());out<<"WAVEfmt ";wr(16);wr(1,2);wr(2,2);wr(R);wr(4*R);wr(4,2);wr(16,2);out<<"data";wr(4*mix.size());
 double peak=0;
 for(auto s:mix)for(double v:{s.l,s.r}){peak=max(peak,abs(v));wr((int)round(clamp(v,-1.,1.)*32767),2);}
 cout<<name<<" length "<<double(mix.size())/R<<" peak "<<peak<<" RMS "<<rms(mix)<<endl;
}
int main(){
 nocturne();master(.134);save("letzter_schnitt");
 cafe();master(.109);save("fruehschicht");
}
