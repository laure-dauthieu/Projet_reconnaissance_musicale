function pics = detection_pics(SdB, P)
%DETECTION_PICS  Étape 3 : carte de constellation (maxima locaux du spectrogramme).
%   pics = detection_pics(SdB, P)    pics = [m, k] (trame, canal), triés par trame
%   detection_pics()                 petite démo
%
%   Un point (m,k) est gardé si :
%     1. c'est le max de son voisinage (±dm trames, ±dk canaux) ;
%     2. il dépasse la médiane de sa bande de marge_dB ;
%     3. il fait partie des plus forts de sa bande sur la seconde (quota rho).
%   On ne garde que la position, qui ne dépend pas du volume.

if nargin == 0, pics = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

[K, M] = size(SdB);

% 1. Max glissant en 2D : deux movmax (pas d'ordfilt2 sans l'Image Processing Toolbox)
Smax = movmax(movmax(SdB, 2*P.dk + 1, 1), 2*P.dm + 1, 2);
estMax = (SdB == Smax);

fk = (0:K-1)' * P.Fe / P.Nfft;               % fréquence de chaque canal
trParSec = round(P.Fe / P.H);                % trames par seconde
nParSec = max(1, round(P.rho / P.Nb));       % pics gardés par bande et par seconde

pics = zeros(0, 2);
for b = 1:P.Nb
    kb = find(fk >= P.bandes(b) & fk < P.bandes(b+1));
    if isempty(kb), continue; end

    % 2. Seuil : médiane de la bande (lissée sur T_mediane secondes) + marge
    seuil = movmedian(median(SdB(kb, :), 1), round(P.T_mediane * P.Fe / P.H)) + P.marge_dB;
    cand = estMax(kb, :) & (SdB(kb, :) >= seuil);

    % 3. Quota : on garde les nParSec plus forts de chaque seconde
    for m0 = 1:trParSec:M
        cols = m0:min(m0 + trParSec - 1, M);
        [kk, mm] = find(cand(:, cols));
        if isempty(kk), continue; end
        v = SdB(sub2ind([K, M], kb(kk), cols(mm)'));
        [~, ordre] = sort(v, 'descend');
        garde = ordre(1:min(nParSec, end));
        pics = [pics; cols(mm(garde))', kb(kk(garde))]; %#ok<AGROW>
    end
end

pics = sortrows(pics, [1 2]);
end

function pics = demo()
P = params_defaut();
x = morceau_synthetique(8, P.Fe, 1);
[SdB, f, t] = calcul_spectrogramme(x, P);
pics = detection_pics(SdB, P);
fprintf('detection_pics : %d pics en 8 s (%.1f pics/s)\n', size(pics, 1), size(pics, 1) / 8);
figure('Name', 'detection_pics');
imagesc(t, f/1000, SdB);  axis xy;  colormap(flipud(gray));  hold on;
plot(t(pics(:, 1)), f(pics(:, 2))/1000, 'r.', 'MarkerSize', 12);
xlabel('temps (s)');  ylabel('fréquence (kHz)');  title('Constellation');
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
