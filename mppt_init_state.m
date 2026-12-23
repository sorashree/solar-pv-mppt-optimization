function st = mppt_init_state()
%MPPT_INIT_STATE  Fresh controller memory. All fields are plain doubles.
st.k     = 0;      % call counter
st.vref  = 0;      % current voltage reference
st.vprev = 0;      % previous measured voltage
st.iprev = 0;      % previous measured current
st.pprev = 0;      % previous measured power
st.dir   = 1;      % last perturbation direction (+1 or -1), used by P&O
end
