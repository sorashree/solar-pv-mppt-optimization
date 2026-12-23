function vref = mppt_inc_fast(v, i, cc)
%MPPT_INC_FAST  Same fixed-step INC as mppt_inc, with scalar persistent state.
%   Bit-identical to mppt_inc_legacy (checked in selftest_round1).
%   Reset with  mppt_inc_fast()  (no arguments).  Usage: vref = mppt_inc_fast(v, i, cc)
%   cc fields: Vinit Vmin Vmax dVinit dV eps_inc dVtol dItol
%#codegen
persistent k vr0 vp ip
if nargin == 0                       % reset
    k = 0;  vr0 = 0;  vp = 0;  ip = 0;  vref = NaN;
    return
end
if isempty(k), k = 0;  vr0 = 0;  vp = 0;  ip = 0; end
if k == 0
    vr = cc.Vinit;
elseif k == 1
    vr = vr0 + cc.dVinit;
else
    vr = vr0;
    dV = v - vp;
    dI = i - ip;
    if abs(dV) < cc.dVtol
        if dI >= cc.dItol
            vr = vr + cc.dV;
        elseif dI <= -cc.dItol
            vr = vr - cc.dV;
        end
    else
        if v > 1e-6, vd = v; else, vd = 1e-6; end
        e = dI / dV + i / vd;
        if e > cc.eps_inc
            vr = vr + cc.dV;
        elseif e < -cc.eps_inc
            vr = vr - cc.dV;
        end
    end
end
if vr < cc.Vmin
    vr = cc.Vmin;
elseif vr > cc.Vmax
    vr = cc.Vmax;
end
k = k + 1;  vr0 = vr;  vp = v;  ip = i;
vref = vr;
end
