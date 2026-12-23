function pvm = pv_static_emulator(pv)
%PV_STATIC_EMULATOR  Current as a function of voltage, built from the supplied I-V data.
%   This is a STATIC curve. It has no dynamics, no converter and no irradiance
%   change. It only answers: "if the PV voltage is V, what is the current?"
%   Use it to test the decision logic of an MPPT algorithm, nothing more.
%
%   The data are linearly interpolated once onto a fine voltage grid (0.005 V,
%   finer than the file near the MPP) so each lookup is a fast index calculation.

Vs = flipud(pv.V(:));            % ascending voltage
Is = flipud(pv.I(:));
[Vs, ia] = unique(Vs);           % guard against repeated voltages
Is = Is(ia);

dv   = 0.005;
Vg   = (Vs(1):dv:Vs(end)).';
Ig   = interp1(Vs, Is, Vg, 'linear');
V0   = Vg(1);
nG   = numel(Vg);

pvm.Vrange = [Vs(1) Vs(end)];
pvm.iOfV   = @(v) lookup_i(v, V0, dv, Ig, nG);
pvm.pOfV   = @(v) v .* lookup_i(v, V0, dv, Ig, nG);
end

function i = lookup_i(v, V0, dv, Ig, nG)
x = (min(max(v, V0), V0 + (nG - 1) * dv) - V0) / dv;
k = min(floor(x), nG - 2);
f = x - k;
i = Ig(k + 1) .* (1 - f) + Ig(k + 2) .* f;
end
