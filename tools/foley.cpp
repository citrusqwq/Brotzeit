// Offline mono Foley generator. Run at workspace root, no sample libraries.
#include <cstdio>
#include <cmath>
#include <algorithm>
#include <random>
#include <vector>
#include <string>
using namespace std;
constexpr double sr=44100, tau=2*M_PI;
mt19937 gen(4083);
double rnd(){return double(gen())/4294967296.;}
double white(){return 2*rnd()-1;}
double smooth(double t){t=clamp(t,0.,1.);return t*t*(3-2*t);}
struct LP{
 double y=0;
 double go(double x,double hz){
  y+=(x-y)*(1-exp(-tau*hz/sr));return y;
 }
};
struct Band{
 LP a,b,c;
 double go(double x,double low,double high){
  auto u=a.go(x,high);
  return c.go(u-b.go(u,low),high)*sqrt(sr/high);
 }
};
using Wave=vector<double>;
void write(string key, Wave& samples,double peak){
 double f=0,p=0,dc=0;
 LP low;
 for(int i=0;i<samples.size();i++){
  double &x=samples[i];
  x=(x-low.go(x,32))*smooth(i/(sr*.001))*smooth((samples.size()-1.-i)/(.014*sr));
  p=max(p,abs(x));f+=x*x;
 }
 auto file=fopen(("Spiel/audio/"+key+".wav").c_str(),"wb");
 auto w=[&](unsigned v,int n=4){for(int i=0;i<n;i++)fputc((v>>(i*8))&255,file);};
 fputs("RIFF",file);w(36+samples.size()*2);fputs("WAVEfmt ",file);w(16);w(1,2);w(1,2);
 w(sr);w(sr*2);w(2,2);w(16,2);fputs("data",file);w(2*samples.size());
 for(double x:samples)w(int(round(x*peak/p*32767)),2);
 fclose(file);
 printf("%s peak %.2f rms %.3f\n",key.c_str(),peak,sqrt(f/samples.size())*peak/p);
}
void saw(int kind, int variant){
 const double D=.145;Wave a(sr*D);
 Band body,rasp,grain,bite,air;
 LP irregular,drift;
 double tooth=rnd(),shard=0,energy=1,crackle=0;
 // Distinct crumb, toasted crust, wet skin, wood and foam.
 double rates[]={91,79,107,76,45};
 double colors[]={.82,1.,1.2,.69,.65};
 double t_rate=rates[kind]*(1+white()*.12),c=colors[kind]*(1+white()*.08);
 for(int i=0;i<a.size();i++){
  double t=i/sr,u=t/D;
  double x=white(),v=white();
  double rough=drift.go(v,52);
  tooth+=t_rate*(1+.11*sin(26*t)+1.4*rough+white()*.1)/sr;
  if(tooth>=1){tooth--;energy=.42+.63*rnd();}
  double teeth=energy*(.21+.90*exp(-5*tooth))*(1+1.8*irregular.go(x,159));
  double bright=(kind==1 || kind==3)?1:.44;
  if(rnd()<(kind==1?.0058:.003))shard=.5+.85*rnd();
  shard*=.981;
  double core=body.go(x,210*c,660*c);
  double scrape=rasp.go(x,690*c,1760*c*(1.18-.53*u));
  double grit=grain.go(v,2060*c,5580*c*(1.15-.42*u));
  double snap=bite.go(x,1300,6950);
  double puff=air.go(v,115,310);
  double cut=core*.29+scrape*.43+grit*(kind==1?.40:.32);
  double raspbody=(sin(tau*tooth*3)+.64*sin(tau*tooth*5)+.37*sin(tau*tooth*8))*.21*exp(-tooth*2.7);
  double sound=(.33+teeth)*cut+.34*bright*shard*snap+.095*puff+.78*raspbody;
  if(kind==2)sound=.56*sound+.29*core+shard*.42*scrape;
  if(kind==3)sound+=teeth*.71*core+.048*sin(tau*(437*t+.02*sin(96*t)));
  if(kind==4)sound=.40*sound+.29*scrape+.19*grit;
  double env=smooth(t/.019)*smooth((D-t)/.099)*(1.08-.34*u);
  a[i]=tanh(1.43*sound)*env;
 }
 write("grain"+to_string(kind)+"_"+to_string(variant),a,kind==1?.54:.46);
}
void drop(){
 Wave air(sr*.344);
 Band wind,hiss,rumble;
 for(int i=0;i<air.size();i++){
  double t=i/sr,u=double(i)/air.size(),x=white();
  double sw=wind.go(x,155,1220-825*u)+.31*hiss.go(x,810,2700-1200*u)+.38*rumble.go(x,69,250);
  air[i]=sw*pow(u,1.3)*smooth((1.-u)*5.5);
 }
 write("fall",air,.38);
 for(int k=0;k<4;k++){
  Wave a(sr*.32);Band wood,dry,low,crush;
  double freq[]={109,155,207,93};
  for(int i=0;i<a.size();i++){
   double t=i/sr,x=white();
   double b=low.go(x,68,269), m=wood.go(x,288,980), h=dry.go(x,1280,3800);
   double rustle=crush.go(x,485,2340);
   double f=freq[k];
   double base=sin(tau*f*(t+.0045*(1-exp(-115*t))))*exp(-23*t);
   double modes=.51*sin(tau*(f*1.95)*t)*exp(-29*t)+.21*sin(tau*(f*3.21)*t)*exp(-54*t);
   double body=(.77*base+modes)*smooth(t/.003);
   double knock=1.1*b*exp(-22*t)+1.12*m*exp(-52*t)+.56*h*exp(-92*t);
   if(k==2)knock+=.48*m*exp(-32*t);
   if(k==3)knock=.66*b*exp(-22*t)+.4*rustle*exp(-28*t);
   a[i]=tanh(.97*(body+knock+rustle*.24*exp(-27*t)));
  }
  write("land"+to_string(k),a,.71);
 }
}
void reward(){
 Wave a(.33*sr);Band snap;
 for(int i=0;i<a.size();i++){
  double t=i/sr;
  // A soft key with a glassy fifth and a tiny bridge noise at release.
  double x=tau*659.255*(t-.00019*exp(-164*t));
  double note=.53*sin(x)*exp(-14*t)+.17*sin(x*2.013)*exp(-29*t)+.075*sin(x*3.98)*exp(-51*t);
  double v=max(t-.035,0.);
  note+=.26*sin(tau*987.767*v)*exp(-18*v)*smooth(v/.006);
  a[i]=note*smooth(t/.004)+.27*snap.go(white(),1000,4600)*exp(-92*t);
 }
 write("reward",a,.50);
}
// Match the in-game 440 ms receipt slide, then leave a short cutter tail.
void receipt(){
 Wave a(.49*sr);
 Band paper,gear,click,rip;
 double step=0;
 for(int i=0;i<a.size();i++){
  double t=i/sr;
  double feed=smooth((t-.012)/.059)*smooth((.416-t)/.048);
  double speed=feed*(1-.21*exp(-pow((t-.172)/.014,2))-.15*exp(-pow((t-.30)/.017,2)));
  step+=(120+speed*153+5*sin(29*t))/sr;
  double roller=sin(tau*step)*.050+sin(tau*step*2)*.035+sin(tau*step*4)*.009;
  double p=white(),x=white();
  double teeth=.32+.68*pow(.5+.5*cos(tau*step*.125),3);
  double mech=gear.go(x,420,1630);
  double paper_noise=paper.go(p,1640,6710);
  double texture=(.026+.10*teeth)*paper_noise+.054*mech;
  double print=feed*(roller*(.56+.44*teeth)+texture)*(.72+.28*cos(tau*step/17));
  double clack=click.go(x,360,2640);
  double edge=rip.go(p,1300,5200);
  auto key=[&](double start,double f,double vol){
    double u=t-start;
    if(u<0)return 0.;
    return vol*smooth(u/.0013)*((.30*clack+.13*edge)*exp(-171*u)
      +(.19*sin(tau*f*u)+.093*sin(tau*2.39*f*u))*exp(-106*u));
  };
  double cut=key(.006,359,.44)+key(.383,635,.92)+key(.433,302,1.14);
  double flutter=.112*edge*smooth((t-.37)/.035)*smooth((.451-t)/.038);
  a[i]=tanh(2.6*(print+cut+flutter));
 }
 write("receipt",a,.67);
}
// Tiny tally mechanism, one rubber stamp, then perforated thermal paper.
void checkout(){
 gen.seed(946121);
 for(bool ok: {true,false}){
  Wave a(.127*sr);
  Band wood,nib;
  for(int i=0;i<a.size();i++){
   double t=i/sr;
   double touch=wood.go(white(),470,2370)*exp(-108*t);
   double scratch=nib.go(white(),1700,5880)*exp(-166*t);
   double f=ok?830.61:392;
   double chime=sin(tau*f*t)*exp(-(ok?42:68)*t)
     +.35*sin(tau*f*2.013*t)*exp(-79*t);
   a[i]=tanh(.38*chime*smooth(t/.002)+touch+.65*scratch);
  }
  write(ok?"check":"miss",a,.52);
 }
 Wave press(.39*sr);
 Band plate,rubber,sheet;
 for(int i=0;i<press.size();i++){
  double t=i/sr;
  double x=plate.go(white(),185,727);
  double y=rubber.go(white(),606,2100);
  double paper=sheet.go(white(),1170,5600);
  double u=max(0.,t-.042);
  double impact=(.53*sin(tau*162*(t+.0018*(1-exp(-165*t))))+.72*x)*exp(-37*t)
       +(.67*y+.34*paper+.28*sin(tau*359*t))*exp(-85*t);
  double spring=(.33*sin(tau*494*u)+.62*y+.34*paper)*smooth(u/.002)*exp(-87*u);
  press[i]=tanh(1.34*impact+spring);
 }
 write("stamp",press,.68);
 for(int i=0;i<press.size();i++){
  double t=i/sr;
  for(int k=0;k<2;k++){
   double u=max(0.,t-(k?.141:.080));
   double w=tau*(k?1318.51:987.767)*u;
   press[i]+=.235*(sin(w)+.17*sin(2.012*w))*exp(-15*u)*smooth(u/.005);
  }
 }
 write("perfect",press,.68);
 Wave paper(.564*sr);
 Band body,rough,crinkle,flap;
 double tooth=0, pulse=0, rip=0, speed=0;
 for(int i=0;i<paper.size();i++){
  double t=i/sr;
  double x=body.go(white(),395,1400);
  double y=rough.go(white(),1130,4680);
  double z=crinkle.go(white(),2570,8770);
  double flick=flap.go(white(),166,640);
  // A wavering line of fibers snapping, followed by a lower paper flap.
  speed=(84+331*smooth((t-.05)/.248))*(.84+.16*cos(114*t));
  tooth+=speed/sr;
  if(tooth>=1.){tooth-=1.;pulse=.23+.92*rnd();}
  if(rnd()<.0047)rip=.25+1.12*rnd();
  pulse*=.964;
  rip*=.933;
  double env=smooth((t-.025)/.056)*smooth((.310-t)/.028);
  double hiss=(.41*x+.45*y+.28*z)*(.075+.78*pulse+.65*rip)*env;
  double dust=(.14*x+.11*y+.09*z)*(.28+rip)*smooth(t/.013)*smooth((.097-t)/.045);
  double snap=(.69*y+.22*z+.42*x)*exp(-149*abs(t-.289));
  double soft=(.165*x+.080*y+.14*flick)*smooth((t-.29)/.047)*smooth((.54-t)/.19);
  paper[i]=tanh(1.62*(hiss+dust+snap+soft));
 }
 write("tear",paper,.66);
}

// Three uneven swallows. A damped throat closure, a liquid cavity opening
// again, and the much quieter bubbles around it.
void drink(){
 gen.seed(1836);
 for(int k=0;k<3;k++){
  double dur=.329+k*.013, f0=1.+(k==0?.02:k==1?-.10:.095);
  Wave a(sr*dur);
  Band breath,water,throat;
  LP jitter;
  double phi=0;
  for(int i=0;i<a.size();i++){
   double t=i/sr;
   double u=t/dur;
   double src=white(), trem=jitter.go(white(),85);
   double gulp=exp(-pow((u-.39)/.14,2));
   double end=exp(-pow((u-.63)/.17,2));
   double rush=smooth(u/.15)*smooth((1.-u)/.50);
   double pitch=(255-134*smooth(u/.45)+66*smooth((u-.41)/.2))*f0;
   phi+=tau*pitch*(1.+.17*trem)/sr;
   double hum=sin(phi)+.50*sin(phi*1.99+.6)+.14*sin(phi*3.12);
   double air=breath.go(src,860,3400);
   double wet=water.go(src,370,1190);
   double low=throat.go(src,132,455);
   a[i]=rush*(.016*air+.038*wet+.08*low)+(.099*gulp+.026*end)*hum;
  }
  auto cavity=[&](double start,double base,double ms,double amp,double rise){
   double phi=0;
   for(int i=start*sr;i<a.size();i++){
    double t=i/sr-start, u=t*1000/ms;
    phi+=tau*base*(1+rise*min(3.,u)+.035*white())/sr;
    double v=sin(phi)+.23*sin(phi*2.08)+.09*sin(phi*2.9);
    a[i]+=v*amp*smooth(t/.003)*exp(-max(0.,u));
   }
  };
  cavity(.043,418*f0,16,.22,-.12);
  cavity(.072+.003*k,273*f0,21,.58,-.12);
  cavity(.155+.013*k,198*f0,30,.79,.17);
  cavity(.181+.013*k,382*f0,17,.32,.13);
  cavity(.223+.013*k,183*f0,19,.29,.12);
  for(int i=0;i<42;i++)cavity(.037+rnd()*.25,360+1750*rnd(),3+7*rnd(),.019+.061*rnd(),.13);
  for(int i=0;i<5;i++)cavity(.11+.013*k+rnd()*.113,210+530*rnd(),6+12*rnd(),.13+.20*rnd(),.19);
  for(double &x:a)x=tanh(.86*x);
  write("gulp"+to_string(k),a,.67);
 }
 Wave rest(.31*sr);
 Band felt;
 for(int i=0;i<rest.size();i++){
  double t=i/sr;
  rest[i]=.16*felt.go(white(),140,950)*exp(-104*t);
  for(double f:{134.,275.,984.,1696.,2743.})
   rest[i]+=sin(tau*f*t)*(f<300?.55:.079)*exp(-(f<300?78.:19.)*t);
 }
 write("coaster",rest,.51);
}

// A soft sweep of fibre across the cutting board.
void sweep(){
 gen.seed(671);
 Wave a(sr*.215);
 Band bristle,wood;
 LP flutter;
 for(int i=0;i<a.size();i++){
  double t=i/sr,u=double(i)/a.size();
  double grit=bristle.go(white(),1220,4700);
  double rasp=wood.go(white(),330,1560);
  double env=smooth(u/.22)*smooth((1.-u)/.69);
  a[i]=env*(.73+.19*sin(98*t)+.85*flutter.go(white(),129))*(grit*.43+rasp*.58);
 }
 write("sweep",a,.43);
}
int main(int argc, char **argv){
 if(argc>1 && string(argv[1])=="sweep"){sweep();return 0;}
 if(argc>1 && string(argv[1])=="drink"){drink();return 0;}
 if(argc>1 && string(argv[1])=="checkout"){checkout();return 0;}
 if(argc>1 && string(argv[1])=="receipt"){receipt();return 0;}
 drop();reward();
 for(int k=0;k<5;k++)for(int n=0;n<5;n++)saw(k,n);
 gen.seed(4083);
 receipt();
 checkout();
 drink();
 sweep();
}
