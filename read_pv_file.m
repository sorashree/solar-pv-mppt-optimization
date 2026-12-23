function [I, V, info] = read_pv_file(dataFile)
%READ_PV_FILE  Read Current_A and Voltage_V from an .xlsx or .csv file.
%   MATLAB path: readtable (base MATLAB).
%   The dlmread branch exists only so the code can be tested in GNU Octave
%   with a CSV copy. In MATLAB R2026b the readtable branch is used.

if ~isfile_compat(dataFile)
    here = fileparts(mfilename('fullpath'));
    alt  = fullfile(here, dataFile);
    if isfile_compat(alt)
        dataFile = alt;
    else
        error('read_pv_file:notFound', ...
            'Cannot find "%s". Put it in the current folder or next to these scripts.', dataFile);
    end
end

info.file = dataFile;

if exist('readtable') > 0 %#ok<EXIST>
    T = readtable(dataFile);
    names = T.Properties.VariableNames;
    info.columns = names;
    iCol = find(strcmpi(names, 'Current_A'), 1);
    vCol = find(strcmpi(names, 'Voltage_V'), 1);
    if isempty(iCol) || isempty(vCol)
        warning('read_pv_file:names', ...
            'Expected columns Current_A and Voltage_V. Using columns 1 and 2 instead.');
        iCol = 1;  vCol = 2;
    end
    I = double(T{:, iCol});
    V = double(T{:, vCol});
else
    M = dlmread(dataFile, ',', 1, 0);      % Octave test path, CSV only
    info.columns = {'Current_A', 'Voltage_V'};
    I = M(:, 1);
    V = M(:, 2);
end
I = I(:);
V = V(:);
end

function tf = isfile_compat(f)
tf = exist(f, 'file') == 2;
end
