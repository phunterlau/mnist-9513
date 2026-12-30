#include <stdio.h>
#include <math.h>
#include <stdint.h>
#define R(p) (*(p)+256*(((p)[1]^128)-128))

                int main(                               void){const                   unsigned
             char m[]={128,                       205,128,11,181,166                  ,180,35
            ,65,144,6,89,192,                110,187,19,94,106,46,74                  ,96,167
          ,16,125,241,24,178,              15,120,19,183,172,114,                     178,207
        ,140,18,192   ,220,164            ,64,140,205,75,241                          ,15,79
        ,139,159      ,13,4,               113,79,43,225,114                        ,141,139
        ,5,32,44     ,199,214               ,149,5,77,  204,                        2,70,87
        ,249,38      ,58,12,5                  ,28,21,                              167,43,
       17,181,28  ,188,166,                    242,85                             ,49,99,58
       ,71,192};unsigned                        char b                             [842]=
        {0},*p=b+58;int                          i,j,                              k,d,h;
       size_t n;while((                         n=fread                            (p,1,
            784,stdin))                           ==784){                       double s
              [10]={0}                            ;uint32_t                      a=0,w;
              for(i=                                784;i--                      ;){p[i
              ]>>=1;}                                for(k=88                  ;k;k--){
             int step                                 =1043*(k                  /44*24
             +k/11%4)                                  ,t=k%11-               6;double
            f=0;for                                     (i=768;                i;i--)
           {a+=step                                     ;for(j                =4;j--;
          ){p[j]=                                    a>>(8*j);}              f+=R(p+
         i)*(R(p                                   +i+t)-R(p+i+              t-53))*
        cos(a);}                                 for(w=0,j=4;j               --;){w
       =w*256+m                                 [k+j-1];}for                 (d=1;d
      <11;d++)                                {s[d-1]+=f*(                  (w*d*d^
     (1ul<<31                              ))-0x1p31);}}                    for(h=
    0,i=1;i<                             10;i++){h=s[i                      ]<s[h]
  ?i:h;}if                            (printf("%d\n"                        ,h)<0)
  {return                            1;}}return n||                        ferror
 (stdin                               )||fflush(                          stdout);}
