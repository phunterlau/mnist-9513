 /*MNIST. A*/       /*tiny neural*/   /*net.*/         /*32*/    /*reverse*/          /*steps.*/              #include<stdio.h>
/*Pass one or*/        /*more*/      /*digits.*/     /*A seed*/  /*lets you*/      #include<time.h>          /*replay a draw.*/
typedef double F   ;enum{W=12,P=W*W    ,D=8,H=18,K= H*(D+12),E=    K+D*H,B0=E+D    };F sqrt(F),cos(F),log(F    ),tanh(F),exp(F);unsigned
long s;const char B[]="f4@noNR]h=X"    "eE74MF=n2Wo" "XacWo3On"    "A6Pf\\7l?ge"    "kEkZXqe2:R2TbaSAi>qAhecg"    "d9M5b`YnIjOB@S>9N3N^bD?^"
"2E\\>45qeCm_=2>" "Yn?==n_[]_WVCGJ"    "37Kb9n^f`e@d" "fAeACbeS"    "fJQUbRA:@D="    "qonRRAiEQ" "EkNANeqi"    "9U?q:>dpB^A:"
"m9cpB^Q7hUToGNA" "7Y5dpB^A6m9dpS^"    "A:mIgoK<QYcl" "[NO@KHE5"    "dfBN@:l5dpR"    "^Q[k]OnLI" "qegpZ[Qa"     "kh98kbBO>6"
"m5dpRXAkjL?`8EYT" "[jK9\\mcf9;nD2_"    ">6]9TqR[=ff;>" "P7T2Y;b]"    "IgUcfG>^83`"    ";:m5dpB[Ab" "R3>7JC6]"    "7h<dYEffR:"
"^:2?9:i5dpBKMRS3" ":6J4FI3`LRiEblBC"    "ON2<9:i9dpRPAf" "US_:K7b<E"    "^92]5BiRSN"    "N6@MNm8dpRQ"          "@gEdoFO@cQ"
"Dj<7P57ecX^nG;a:" "m9dpS`QkIXoXPaRY"    "Pf?I?ELdcM_nU;" "a6m5dpR_"    "@jQ9oYHmVWO"    "[:I8SaBfAWoDZ"         "A:m5dpBZA"
"6l9X]CkXB" "_<2]4gQ2k9Rl" "B^A:m522"    "2222222kM2BqQ2RqQ2RqM2VqM2"    "VpM2VpM2Vq9"    "22G322222";int q       (int i){
return((B[i /3]-50)>>(i%3* 2)&3)*2-3;    }F u(void){s=(1664525*s+    1013904223)&    0xffffffffu;return(          (F)s+.5)*
0x1p-32;}F f(F*x,int b,  int n){F v    =0;for(int i=0;i<n;i++){v+=x    [i]*q(b+i);}    return v;}void gen        (int d,F*x)
{F h[H],l[D ];for(int i=0; i<D;i++){F    a=u();l[i]=sqrt(-2*log(a))*    cos(           6.2831853*u());}         for(F t=0;t<
32;t++){F a  =t/32,r=   sqrt((31-t)    /(32-t)),z =sqrt((t+1)/32)-    r*sqrt(a);for       (int j=0;j<H;          j++){int b=
H*D+j;h[j]= tanh(.044028 *f(l,j*D,D    )+.19582*(q (b+d*H)+a*q(b+10    *H)+q(b+11*H)    ));}for( int i=0;i<D;    i++){l[i]=r
*l[i]+z*(  .10981*f(h,K   +i*H,H)+    .095415*q(E +i));}}for(int    i=0;i<P;i++){    x[i]=1/(1+ exp(2-.26568     *f(l,B0+i*D
,D)-.38773* q(B0+P*D+i)   ));}}int    main(int c, char**a){if(c<    2||c>3){    return 1;}   for(int i=1         ;i<c;i++){
char*b=a[i]  ;s=0;do{   unsigned d=    (unsigned)( *b-'0');if(d>    9){return 1;}    s=s*10+d;} while(*++b)       ;}struct
timespec t;  if(c<3){s       =                    timespec_get(    &t,TIME_UTC)?    (unsigned long)t.tv_nsec    :0;}char*p=a
[1];while(  *p){F x[4]  [P];int n=0    ;for(;n<4  &&*p;n++,p++)    {gen(*p-'0',x    [n]);}for(int i=0;i<P;i     +=W){for(int
j=0;j<n*W;   j++){if(j   &&!(j%W)){    printf("  "  " ");}int d    ="  .:-=+*#%"    "@"[(int)(10*x[j/W][          i+j%W])];
printf("%c"   "%c",d,   d);}puts(""    );}if(*p){   puts("");}}    return ferror       (stdout)||             fflush(stdout);}
