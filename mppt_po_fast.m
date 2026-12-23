function vref = mppt_po_fast(v, i, cc)
%MPPT_PO_FAST  Same P&O algorithm as mppt_po, with scalar persistent state.
%   No state struct is passed in or returned, which removes the struct copy/return
%   cost of every call. Math and output are bit-identical to mppt_po_legacy
%   (checked in selftest_round1). Reset the state with  mppt_po_fast()  (no arguments).
%   Usage: vref = mppt_po_fast(v, i, cc)   cc fields: Vinit Vmin Vmax dVinit dV
%#codegen
persistent k vr0 pp dr
if nargin == 0                       % reset
    k = 0;  vr0 = 0;  pp = 0;  dr = 1;  vref = NaN;
    return
end
if isempty(k), k = 0;  vr0 = 0;  pp = 0;  dr = 1; end
p = v * i;
if k == 0
    vr = cc.Vinit;
elseif k == 1
    dr = 1;
    vr = vr0 + cc.dVinit;
else
    if p < pp
        dr = -dr;
    end
    vr = vr0 + dr * cc.dV;
end
if vr < cc.Vmin
    vr = cc.Vmin;
elseif vr > cc.Vmax
    vr = cc.Vmax;
end
k = k + 1;  vr0 = vr;  pp = p;
vref = vr;
end
