#import "Nose.h"
#import "Kernels.h"
#include <mach/mach_time.h>
#include <math.h>

NSString *PFRaceReport(NSString *task,NSUInteger count,NSUInteger repeats,double c,double a) {
    double ratio=c/MAX(a,.000001);
    NSString *winner=fabs(ratio-1)<.05?@"Czasy różnią się o mniej niż 5%.":ratio>1?@"W tej próbie krótszy czas ma assembler.":@"W tej próbie krótszy czas ma kod C.";
    return [NSString stringWithFormat:@"%@\n\nKod C: %.3f ms\nAssembler: %.3f ms\n%@\nC / ASM: %.2f×\n\nWyniki zgodne dla %lu przypadków. Mediana 7 prób po %lu sprawdzeń, po rozgrzewce i ze zmianą kolejności.\n\nMniej ms = szybciej. To test jednej funkcji, nie szybkości całej gry. Wynik zależy od obciążenia. Na Apple Silicon mierzymy kod tłumaczony przez Rosettę.",task,c,a,winner,ratio,(unsigned long)count,(unsigned long)(count*repeats)];
}

static volatile uint64_t CardRaceSink;
static double CardRaceTime(int (*check)(const PFCardMove *),const PFCardMove *cases,NSUInteger count) {
    uint64_t sum=0,start=mach_absolute_time();
    for(NSUInteger repeat=0;repeat<128;repeat++)
        for(NSUInteger i=0;i<count;i++) sum+=check(cases+i);
    uint64_t end=mach_absolute_time();CardRaceSink=sum;
    mach_timebase_info_data_t base;mach_timebase_info(&base);
    return (double)(end-start)*base.numer/base.denom/1000000.0;
}

NSString *PFCardCPURace(BOOL freeCell,NSInteger difficulty) {
#if !defined(__x86_64__)
    return @"Wyścig wymaga wersji Intel x86-64. Ten proces używa wersji C dla ARM64.";
#else
    difficulty=MAX(0,MIN(2,difficulty));
    PFCardMove cases[6000];NSUInteger count=0,cellCount=6-2*difficulty;
    for(unsigned suit=0;suit<4;suit++) for(unsigned rank=1;rank<=13;rank++) {
        for(unsigned target=0;target<=52;target++) {
            unsigned capacity=freeCell?MIN(52,(1+target%(cellCount+1))<<(target%4)):52;
            PFCardMove m={rank,suit,target?(target-1)%13+1:0,target?(target-1)/13:0,
                1+target%rank,capacity,PFCardTableau,freeCell};
            cases[count++]=m;
        }
        for(unsigned targetSuit=0;targetSuit<4;targetSuit++) for(unsigned targetRank=0;targetRank<=13;targetRank++) {
            PFCardMove m={rank,suit,targetRank,targetSuit,1,52,PFCardFoundation,freeCell};
            cases[count++]=m;
        }
        if(freeCell) for(unsigned occupied=0;occupied<2;occupied++) {
            PFCardMove m={rank,suit,occupied?7:0,0,1,52,PFCardCell,1};cases[count++]=m;
        }
    }
    for(NSUInteger i=0;i<count;i++)
        if(PFCardAcceptC(cases+i)!=PFCardAcceptAsm(cases+i))
            return @"Niezgodne wyniki C i assemblera. Wyścig został przerwany.";
    CardRaceTime(PFCardAcceptC,cases,count);CardRaceTime(PFCardAcceptAsm,cases,count);
    NSMutableArray *c=[NSMutableArray array],*a=[NSMutableArray array];
    for(NSUInteger round=0;round<7;round++) {
        if(round%2) {
            [a addObject:@(CardRaceTime(PFCardAcceptAsm,cases,count))];
            [c addObject:@(CardRaceTime(PFCardAcceptC,cases,count))];
        } else {
            [c addObject:@(CardRaceTime(PFCardAcceptC,cases,count))];
            [a addObject:@(CardRaceTime(PFCardAcceptAsm,cases,count))];
        }
    }
    [a sortUsingSelector:@selector(compare:)];[c sortUsingSelector:@selector(compare:)];
    NSString *task=freeCell?[NSString stringWithFormat:@"FreeCell · %@\nKolory, kolejność, stosy końcowe i limit przenoszenia ciągu.",@[@"łatwy",@"standardowy",@"trudny"][difficulty]]:@"Klasyczny pasjans\nKolory, kolejność, króle na pustych kolumnach i stosy końcowe.";
    return PFRaceReport(task,count,128,[c[3] doubleValue],[a[3] doubleValue]);
#endif
}
