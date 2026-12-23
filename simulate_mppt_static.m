function res = simulate_mppt_static(ctrlFcn, cc, pvm, vstart, simcfg)
%SIMULATE_MPPT_STATIC  Run one MPPT controller against the static I-V curve.
%   Each sample: measure (v,i) at the present operating point -> controller ->
%   new voltage reference -> operating voltage moves toward it.
%   simcfg.alpha = 1 means the voltage reaches the reference in one sample.
%   This tests decision logic only. It is NOT a converter or dynamic PV test.

n   = simcfg.nSamples;
cc.Vinit = vstart;
st  = mppt_init_state();
vop = vstart;

res.v    = zeros(n, 1);
res.i    = zeros(n, 1);
res.p    = zeros(n, 1);
res.vref = zeros(n, 1);

for k = 1:n
    iop = pvm.iOfV(vop);
    vm = vop;  im = iop;
    if simcfg.noise_pct > 0
        vm = vop * (1 + simcfg.noise_pct / 100 * randn());
        im = iop * (1 + simcfg.noise_pct / 100 * randn());
    end
    [vref, st] = ctrlFcn(vm, im, st, cc);
    res.v(k)    = vop;
    res.i(k)    = iop;
    res.p(k)    = vop * iop;
    res.vref(k) = vref;
    vop = vop + simcfg.alpha * (vref - vop);
end
end
