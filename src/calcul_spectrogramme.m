function [SdB, f, t] = calcul_spectrogramme(x, P)
%CALCUL_SPECTROGRAMME  Étape 2 : spectrogramme en dB (fenêtre de Hann, recouvrement 50 %).
%   [SdB, f, t] = calcul_spectrogramme(x, P)
%   calcul_spectrogramme()                     petite démo
%
%   SdB : K canaux x M trames. La trame m commence à l'échantillon (m-1)H + 1,
%   donc décaler x de m0*H décale le spectrogramme de m0 trames.

if nargin == 0, [SdB, f, t] = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

w = hann(P.N, 'periodic');
[X, f, t] = spectrogram(x, w, P.N - P.H, P.Nfft, P.Fe);
SdB = 10*log10(abs(X).^2 + eps);             % + eps pour éviter log(0)
end

function [SdB, f, t] = demo()
P = params_defaut();
x = morceau_synthetique(5, P.Fe, 1);
[SdB, f, t] = calcul_spectrogramme(x, P);
fprintf('calcul_spectrogramme : %d canaux x %d trames\n', size(SdB, 1), size(SdB, 2));
figure('Name', 'calcul_spectrogramme');
imagesc(t, f/1000, SdB);  axis xy;  colorbar;
xlabel('temps (s)');  ylabel('fréquence (kHz)');  title('Spectrogramme (dB)');
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
