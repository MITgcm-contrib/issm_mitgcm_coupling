# check_commons.py build_dir ...: do all object files agree on the size of each shared memory block, and did the linker reserve enough?
import subprocess,sys,glob,collections
for B in sys.argv[1:]:
    S=collections.defaultdict(lambda:collections.defaultdict(list)); fs=glob.glob(B+'/*.o'); out=subprocess.run(['nm','-A','-m']+fs,capture_output=True,text=True).stdout
    for l in out.splitlines():
        if '(common)' in l:
            p=l.split(); nm=p[-1]; i=p.index('(common)'); S[nm][int(p[i-1],16)].append(p[0].split('/')[-1].rstrip(':'))
    m=subprocess.run(['nm','-n',B+'/mitgcmuv'],capture_output=True,text=True).stdout.split('\n'); A=[(int(x.split()[0],16),x.split()[-1]) for x in m if len(x.split())==3]; room={n:A[k+1][0]-a for k,(a,n) in enumerate(A[:-1])}
    bad=0
    for n,s in S.items():
        if len(s)>1 or max(s)>room.get(n,1e18): bad+=1; print('  %s %s: sizes'%(B,n),{k:(len(v),v[:4]) for k,v in s.items()},'reserved',room.get(n))
    print(B,'blocks',len(S),'inconsistent or too small:',bad)
