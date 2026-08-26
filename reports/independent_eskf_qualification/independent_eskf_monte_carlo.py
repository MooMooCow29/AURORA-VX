import numpy as np, json, math, time, sys
from pathlib import Path

# Hamilton quaternion, body->world

def qnorm(q):
    q=np.asarray(q,float); n=np.linalg.norm(q)
    if n<1e-12 or not np.isfinite(n): return np.array([1.,0,0,0])
    q=q/n
    return -q if q[0]<0 else q

def qmul(a,b):
    aw=a[0]; av=a[1:]; bw=b[0]; bv=b[1:]
    return np.r_[aw*bw-av@bv, aw*bv+bw*av+np.cross(av,bv)]

def qconj(q): return np.r_[q[0],-q[1:]]

def qexp(d):
    th=np.linalg.norm(d)
    if th<1e-10: return qnorm(np.r_[1.,0.5*d])
    return np.r_[np.cos(th/2), np.sin(th/2)*d/th]

def qint(q,w,dt): return qnorm(qmul(q,qexp(w*dt)))

def qrot(q):
    w,x,y,z=qnorm(q)
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],
                     [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],
                     [2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])

def qeuler(q):
    R=qrot(q)
    return np.array([np.arctan2(R[2,1],R[2,2]),np.arcsin(np.clip(-R[2,0],-1,1)),np.arctan2(R[1,0],R[0,0])])

def skew(v):
    x,y,z=v
    return np.array([[0,-z,y],[z,0,-x],[-y,x,0.]])

def wrap(a): return np.arctan2(np.sin(a),np.cos(a))

class ESKF:
    def __init__(self, rng):
        self.p=rng.normal(0,0.7,3)
        self.v=rng.normal(0,0.2,3)
        self.q=qexp(rng.normal(0,np.deg2rad(1.2),3))
        self.bg=np.zeros(3); self.ba=np.zeros(3)
        sig=np.r_[np.ones(3)*0.75,np.ones(3)*0.25,np.ones(3)*np.deg2rad(1.5),np.ones(3)*np.deg2rad(.12),np.ones(3)*.05]
        self.P=np.diag(sig**2)
        self.last_gnss=-np.inf
        self.nis=[]; self.rejects=0; self.accepts=0
    def prop(self, gyro, acc, dt):
        g=np.array([0,0,-9.80665])
        w=gyro-self.bg; f=acc-self.ba
        self.q=qint(self.q,w,dt)
        R=qrot(self.q); aw=R@f+g
        self.p=self.p+self.v*dt+0.5*aw*dt*dt
        self.v=self.v+aw*dt
        F=np.zeros((15,15)); F[0:3,3:6]=np.eye(3)
        F[3:6,6:9]=-R@skew(f); F[3:6,12:15]=-R
        F[6:9,6:9]=-skew(w); F[6:9,9:12]=-np.eye(3)
        Phi=np.eye(15)+F*dt
        Q=np.zeros((15,15))
        Q[3:6,3:6]=(.055**2)*np.eye(3)
        Q[6:9,6:9]=(np.deg2rad(.11)**2)*np.eye(3)
        Q[9:12,9:12]=(np.deg2rad(.006)**2)*np.eye(3)
        Q[12:15,12:15]=(.0025**2)*np.eye(3)
        self.P=Phi@self.P@Phi.T+Q*dt
        self.P=(self.P+self.P.T)/2
    def upd(self, innov,H,R, gate_sigma=5):
        innov=np.atleast_1d(innov).astype(float)
        S=H@self.P@H.T+np.atleast_2d(R)
        try: nis=float(innov@np.linalg.solve(S,innov))
        except np.linalg.LinAlgError:
            self.rejects+=1; return False
        self.nis.append((len(innov),nis))
        if not np.isfinite(nis) or nis>gate_sigma**2*len(innov):
            self.rejects+=1; return False
        K=np.linalg.solve(S,H@self.P).T
        dx=K@innov
        self.p+=dx[0:3]; self.v+=dx[3:6]
        # Right-multiplicative error correction (body-frame small angle)
        self.q=qnorm(qmul(self.q,qexp(dx[6:9])))
        self.bg+=dx[9:12]; self.ba+=dx[12:15]
        A=np.eye(15)-K@H
        self.P=A@self.P@A.T+K@np.atleast_2d(R)@K.T
        self.P=(self.P+self.P.T)/2
        self.accepts+=1; return True

def truth(t):
    # Smooth 3-D trajectory and body motion.
    p=np.array([1.8*t+15*np.sin(.045*t), 18*np.sin(.035*t), 45+6*np.sin(.07*t)])
    v=np.array([1.8+.675*np.cos(.045*t), .63*np.cos(.035*t), .42*np.cos(.07*t)])
    a=np.array([-.030375*np.sin(.045*t), -.02205*np.sin(.035*t), -.0294*np.sin(.07*t)])
    e=np.array([np.deg2rad(4)*np.sin(.18*t),np.deg2rad(3)*np.sin(.15*t),.018*t+.15*np.sin(.05*t)])
    ed=np.array([np.deg2rad(4)*.18*np.cos(.18*t),np.deg2rad(3)*.15*np.cos(.15*t),.018+.15*.05*np.cos(.05*t)])
    # Euler -> q
    cr,sr=np.cos(e[0]/2),np.sin(e[0]/2); cp,sp=np.cos(e[1]/2),np.sin(e[1]/2); cy,sy=np.cos(e[2]/2),np.sin(e[2]/2)
    q=qnorm(np.array([cr*cp*cy+sr*sp*sy,sr*cp*cy-cr*sp*sy,cr*sp*cy+sr*cp*sy,cr*cp*sy-sr*sp*cy]))
    phi,theta=e[0],e[1]
    # Euler rates -> body rates for 3-2-1
    Tinv=np.array([[1,0,-np.sin(theta)],[0,np.cos(phi),np.sin(phi)*np.cos(theta)],[0,-np.sin(phi),np.cos(phi)*np.cos(theta)]])
    w=Tinv@ed
    return p,v,a,q,w

def run(seed, duration=45.,dt=.02):
    rng=np.random.default_rng(seed)
    f=ESKF(rng)
    p0,v0,a0,q0,w0=truth(0.0)
    f.p=p0+rng.normal(0,0.7,3)
    f.v=v0+rng.normal(0,0.2,3)
    f.q=qnorm(qmul(q0,qexp(rng.normal(0,np.deg2rad(1.2),3))))
    bg_true=rng.normal(0,np.deg2rad(.08),3)
    ba_true=rng.normal(0,.035,3)
    outage_start=rng.uniform(18,28); outage_duration=rng.uniform(10,17); outage_end=outage_start+outage_duration
    n=int(duration/dt)+1
    pe=[]; ae=[]; tarr=[]; drop=[]; pos_nees=[]
    recovered=None
    outlier_attempts=0; outlier_rejected=0; nominal_attempts=0; nominal_accepted=0
    for k in range(n):
        t=k*dt; p,v,a,q,w=truth(t); Rbw=qrot(q)
        specific=Rbw.T@(a-np.array([0,0,-9.80665]))
        gyro=w+bg_true+rng.normal(0,np.deg2rad(.09),3)
        acc=specific+ba_true+rng.normal(0,.035,3)
        f.prop(gyro,acc,dt)
        # baro 25Hz
        if k%2==0:
            H=np.zeros((1,15)); H[0,2]=1
            f.upd(np.array([p[2]+rng.normal(0,.22)-f.p[2]]),H,np.array([[.22**2]]))
        # mag yaw 20Hz for stable heading correction
        if k%2==0:
            yaw=qeuler(q)[2]+rng.normal(0,np.deg2rad(.7)); yhat=qeuler(f.q)[2]
            H=np.zeros((1,15)); H[0,8]=1
            f.upd(np.array([wrap(yaw-yhat)]),H,np.array([[np.deg2rad(.7)**2]]))
        # GNSS 10Hz, dropout
        in_drop=outage_start<=t<=outage_end
        if k%5==0 and not in_drop:
            is_outlier=rng.random()<0.03
            pos_meas=p+rng.normal(0,.55,3)
            vel_meas=v+rng.normal(0,.12,3)
            if is_outlier:
                direction=rng.normal(size=3); direction/=np.linalg.norm(direction)
                pos_meas += direction*rng.uniform(12,28)
                vel_meas += rng.normal(0,2.0,3)
                outlier_attempts += 2
            else:
                nominal_attempts += 2
            H=np.zeros((3,15)); H[:,0:3]=np.eye(3)
            accepted_pos=f.upd(pos_meas-f.p,H,.55**2*np.eye(3))
            H=np.zeros((3,15)); H[:,3:6]=np.eye(3)
            accepted_vel=f.upd(vel_meas-f.v,H,.12**2*np.eye(3))
            if is_outlier:
                outlier_rejected += int(not accepted_pos)+int(not accepted_vel)
            else:
                nominal_accepted += int(accepted_pos)+int(accepted_vel)
            if accepted_pos or accepted_vel: f.last_gnss=t
        p_err=np.linalg.norm(f.p-p)
        dq=qmul(qconj(f.q),q); att=2*np.arctan2(np.linalg.norm(dq[1:]),abs(dq[0]))
        pe.append(p_err); ae.append(att); tarr.append(t); drop.append(in_drop)
        Pp=f.P[:3,:3]
        try: pos_nees.append(float((f.p-p)@np.linalg.solve(Pp,f.p-p)))
        except: pos_nees.append(np.nan)
        if t>outage_end and recovered is None and p_err<2.0: recovered=t-outage_end
        if not np.all(np.isfinite(f.P)) or not np.all(np.isfinite(f.p)) or p_err>100:
            return {'seed':seed,'diverged':True,'outage_start':outage_start,'outage_duration':outage_duration}
    pe=np.array(pe); ae=np.array(ae); tarr=np.array(tarr); drop=np.array(drop); pos_nees=np.array(pos_nees)
    nis3=[n for d,n in f.nis if d==3]; nis1=[n for d,n in f.nis if d==1]
    return {'seed':seed,'diverged':False,'outage_start':outage_start,'outage_duration':outage_duration,
            'pos_rmse':float(np.sqrt(np.mean(pe**2))),'att_rmse_deg':float(np.rad2deg(np.sqrt(np.mean(ae**2)))),
            'max_outage_error':float(np.max(pe[drop])),'final_error':float(pe[-1]),
            'recovery_time':None if recovered is None else float(recovered),
            'pos_nees_mean':float(np.nanmean(pos_nees)),
            'nis3_mean':float(np.mean(nis3)) if nis3 else None,'nis1_mean':float(np.mean(nis1)) if nis1 else None,
            'acceptance_rate':float(f.accepts/max(1,f.accepts+f.rejects)),
            'bg_error_deg_s':float(np.linalg.norm(np.rad2deg(f.bg-bg_true))),
            'ba_error':float(np.linalg.norm(f.ba-ba_true)),
            'outlier_attempts':outlier_attempts,'outlier_rejected':outlier_rejected,
            'nominal_attempts':nominal_attempts,'nominal_accepted':nominal_accepted}

def main(ntrials=100):
    import multiprocessing as mp
    st=time.time()
    workers=min(8, max(1, mp.cpu_count()-1))
    with mp.Pool(workers) as pool:
        results=pool.map(run,[1000+i for i in range(ntrials)])
    good=[r for r in results if not r['diverged']]
    def vals(k): return np.array([r[k] for r in good if r.get(k) is not None],float)
    summary={'trials':ntrials,'workers':workers,'divergences':ntrials-len(good),'divergence_rate':(ntrials-len(good))/ntrials,'runtime_s':time.time()-st}
    for k in ['pos_rmse','att_rmse_deg','max_outage_error','final_error','recovery_time','pos_nees_mean','nis3_mean','nis1_mean','acceptance_rate','bg_error_deg_s','ba_error']:
        a=vals(k)
        summary[k]={'mean':float(np.mean(a)),'p50':float(np.percentile(a,50)),'p95':float(np.percentile(a,95)),'max':float(np.max(a))} if len(a) else None
    total_outliers=sum(r.get('outlier_attempts',0) for r in good)
    total_rejected=sum(r.get('outlier_rejected',0) for r in good)
    total_nominal=sum(r.get('nominal_attempts',0) for r in good)
    total_nominal_accepted=sum(r.get('nominal_accepted',0) for r in good)
    summary['outlier_rejection_rate']=total_rejected/max(1,total_outliers)
    summary['nominal_gnss_acceptance_rate']=total_nominal_accepted/max(1,total_nominal)
    summary['outlier_measurements']=total_outliers
    summary['pass_criteria']={
        'divergence_rate_le_0_01':summary['divergence_rate']<=.01,
        'p95_position_rmse_lt_2m':summary['pos_rmse']['p95']<2,
        'p95_outage_error_lt_15m':summary['max_outage_error']['p95']<15,
        'p95_attitude_rmse_lt_3deg':summary['att_rmse_deg']['p95']<3,
        'p95_recovery_lt_8s':(summary['recovery_time'] is not None and summary['recovery_time']['p95']<8),
        'outlier_rejection_gt_0_90':summary['outlier_rejection_rate']>0.90,
        'nominal_gnss_acceptance_gt_0_95':summary['nominal_gnss_acceptance_rate']>0.95,
    }
    out={'summary':summary,'trials_detail':results}
    Path(__file__).with_name('results.json').write_text(json.dumps(out,indent=2))
    print(json.dumps(summary,indent=2))

if __name__=='__main__': main(int(sys.argv[1]) if len(sys.argv)>1 else 100)
