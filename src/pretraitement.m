function x = pretraitement(entree, P, Fe0)
%PRETRAITEMENT  Étape 1 : passage en mono et rééchantillonnage à P.Fe (8 kHz).
%   x = pretraitement('morceau.mp3', P)
%   x = pretraitement(signal, P, Fe0)     signal échantillonné à Fe0
%   pretraitement()                       petite démo
%
%   On utilise resample (et pas x(1:k:end)) car il filtre avant de sous-échantillonner :
%   sinon les aigus se replieraient sous 4 kHz et donneraient de faux pics.

if nargin == 0, x = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

if ischar(entree) || isstring(entree)
    [x, Fe0] = audioread(entree);
else
    x = entree;
    if nargin < 3
        error('pretraitement:Fe0', 'Il faut donner Fe0 avec un signal.');
    end
end

x = double(x);
if isrow(x), x = x(:); end
x = mean(x, 2);                              % stéréo -> mono
if Fe0 ~= P.Fe
    x = resample(x, P.Fe, Fe0);
end
end

function x = demo()
P = params_defaut();
s = morceau_synthetique(3, 44100, 1);
x = pretraitement([s, 0.5*s], P, 44100);     % faux stéréo à 44,1 kHz
fprintf('pretraitement : stéréo 44,1 kHz (%d éch.) -> mono 8 kHz (%d éch.)\n', numel(s), numel(x));
figure('Name', 'pretraitement');
plot((0:numel(x)-1) / P.Fe, x);
xlabel('temps (s)');  ylabel('amplitude');  title('Signal prétraité (mono, 8 kHz)');
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
