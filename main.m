%MAIN  Chaîne « jouet » : on indexe 3 morceaux et on en reconnaît un extrait.
%   On prend Tq secondes du morceau 2 à un instant au hasard, on l'identifie,
%   puis on trace :
%     1. le spectrogramme de l'extrait avec ses pics (constellation) ;
%     2. l'histogramme des δ pour un mauvais morceau et pour le bon.
%   Ce qu'on attend : un pic net dans l'histogramme du bon morceau.
%
%   Avec data/fma_small, on prend 3 vrais morceaux ; sinon 3 morceaux synthétiques.

clear; close all;
racine = fileparts(mfilename('fullpath'));
addpath(fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
rng(1);

%% Les 3 morceaux de référence
fichiers = dir(fullfile(racine, 'data', 'fma_small', '**', '*.mp3'));
ref = cell(3, 1);  Fe0 = zeros(3, 1);  noms = cell(3, 1);
if numel(fichiers) >= 3
    choix = randperm(numel(fichiers), 3);
    for i = 1:3
        f = fichiers(choix(i));
        [ref{i}, Fe0(i)] = audioread(fullfile(f.folder, f.name));
        noms{i} = f.name;
    end
else
    for i = 1:3
        Fe0(i) = 44100;
        ref{i} = morceau_synthetique(30, Fe0(i), i);
        noms{i} = sprintf('synthétique %d', i);
    end
end

%% Indexation
tic;
refPre = cell(3, 1);
for i = 1:3
    refPre{i} = pretraitement(ref{i}, P, Fe0(i));
end
INDEX = construire_index(refPre, P, noms);
fprintf('Index : %d entrées, construit en %.2f s\n', numel(INDEX.cle), toc);

%% Requête : Tq secondes du morceau 2
vrai = 2;
fe = Fe0(vrai);
nq = round(P.Tq * fe);
debut = randi(size(ref{vrai}, 1) - nq);      % au hasard, donc pas aligné sur les trames
y = ref{vrai}(debut:debut + nq - 1, :);

tic;
R = identifier(pretraitement(y, P, fe), INDEX, P);
fprintf('Extrait de « %s » à %.2f s\n', noms{vrai}, (debut - 1) / fe);
if R.id > 0
    fprintf('Réponse : « %s », score %d (seuil %d), position %.2f s, en %.0f ms\n', ...
        noms{R.id}, R.score, P.s_thr, R.delta * P.H / P.Fe, 1000 * toc);
else
    fprintf('Réponse : inconnu (meilleur score %d < %d)\n', R.score, P.s_thr);
end
fprintf('Scores des 3 morceaux : %s\n', mat2str(R.scores'));

%% Figure 1 : spectrogramme + constellation
[~, f, t] = calcul_spectrogramme(pretraitement(y, P, fe), P);
fig1 = nouvelle_figure(17, 7);
imagesc(t, f / 1000, R.SdB);  axis xy;  hold on;
colormap(fig1, flipud(gray));
v = sort(R.SdB(:));
clim([v(round(0.25 * end)), v(round(0.995 * end))]);   % sinon tout paraît blanc
cb = colorbar;  cb.Label.String = 'S_{dB} (dB)';
plot(t(R.pics(:, 1)), f(R.pics(:, 2)) / 1000, 'o', 'MarkerSize', 3.5, ...
    'MarkerFaceColor', [0.85 0.10 0.10], 'MarkerEdgeColor', 'w', 'LineWidth', 0.4);
yline(P.f_min / 1000, '--', 'Color', [0 0.45 0.74], 'LineWidth', 1.3);
xlabel('temps (s)');  ylabel('fréquence (kHz)');

%% Figure 2 : histogrammes des δ (un mauvais morceau, puis le bon)
autre = mod(vrai, 3) + 1;
morceaux = [autre, vrai];
titres = {'(a) autre morceau', '(b) bon morceau'};
couleurs = [0 0.45 0.74; 0.85 0.33 0.10];
fig2 = nouvelle_figure(17, 6.5);
tl = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for j = 1:2
    c = morceaux(j);
    ax = nexttile(tl);  hold(ax, 'on');
    d = R.app(R.app(:, 1) == c, 2);
    if isempty(d), d = 0; end
    [delta, ~, ic] = unique(d);
    nVotes = accumarray(ic, 1);
    stem(ax, delta, nVotes, 'Marker', 'none', 'Color', couleurs(j, :), 'LineWidth', 1, ...
        'ShowBaseLine', 'off');
    grid(ax, 'on');  box(ax, 'on');
    xlabel(ax, 'décalage \delta = m_{réf} − m_{req} (trames)');  ylabel(ax, 'nombre d''appariements');
    title(ax, sprintf('%s : score %d', titres{j}, R.scores(c)), 'FontSize', 9);
    if j == 1
        yticks(ax, 0:max(nVotes));  ylim(ax, [0 max(nVotes) + 0.5]);
    else
        [smax, im] = max(nVotes);
        text(ax, delta(im), smax, sprintf('  pic à \\delta = %d trames\n  (t_0 estimé = %.2f s)', ...
            delta(im), delta(im) * P.H / P.Fe), 'VerticalAlignment', 'top', 'FontSize', 8);
        ylim(ax, [0 smax * 1.08]);
    end
end

%% Sauvegarde pour le rapport
sauver_figure(fig1, 'constellation', 13);
sauver_figure(fig2, 'histogramme_delta', 13);
