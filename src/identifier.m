function R = identifier(x, INDEX, P)
%IDENTIFIER  Étape 5b : retrouve de quel morceau vient l'extrait x.
%   R = identifier(x, INDEX, P)    x prétraité
%   R = identifier(x, INDEX)       mêmes réglages que l'index (INDEX.P)
%   identifier()                   petite démo
%
%   Chaque clé de l'extrait trouvée dans l'index vote pour un décalage
%   δ = m_réf - m_req. Pour le bon morceau, presque tous les votes tombent
%   sur le même δ : le score est la hauteur de ce pic.
%
%   R.id      morceau reconnu (0 = inconnu, si score < s_thr)
%   R.id_max  meilleur morceau, même sous le seuil
%   R.score   son score ;  R.delta : son δ (position = delta*H/Fe secondes)
%   R.scores  score de chaque morceau
%   R.app     appariements [id, δ, m_req, m_réf]
%   R.nCles, R.pics, R.SdB   pour l'affichage

if nargin == 0, R = demo(); return; end
if nargin < 3 || isempty(P)
    P = INDEX.P;              % sinon les clés ne correspondraient pas
end

[E, R.pics, R.SdB] = empreintes_signal(x, P);
R.nCles = size(E, 1);
nM = numel(INDEX.noms);

% On cherche chaque clé de la requête dans l'index
[trouve, loc] = ismember(uint32(E(:, 1)), INDEX.ucle);
mq = E(trouve, 2);
debut = double(INDEX.debut(loc(trouve)));
nb = double(INDEX.nb(loc(trouve)));

% Une clé peut avoir plusieurs entrées : on lit debut, debut+1, ..., debut+nb-1
if isempty(nb)
    R.app = zeros(0, 4);                     % aucune clé en commun
else
    total = sum(nb);
    rang = (1:total)' - repelem(cumsum([0; nb(1:end-1)]), nb) - 1;    % 0, 1, ..., nb-1
    idx = repelem(debut, nb) + rang;
    mq = repelem(mq, nb);
    mr = double(INDEX.m1(idx));
    R.app = [double(INDEX.id(idx)), mr - mq, mq, mr];
end

% Histogramme des δ de chaque morceau ; le score est la hauteur du pic
R.scores = zeros(nM, 1);
R.deltas = zeros(nM, 1);
if ~isempty(R.app)
    dmin = min(R.app(:, 2));                 % δ peut être négatif : on décale
    col = R.app(:, 2) - dmin + 1;
    V = accumarray([R.app(:, 1), col], 1, [nM, max(col)], [], [], true);
    [s, c] = max(V, [], 2);
    R.scores = full(s);
    R.deltas = full(c) + dmin - 1;
end

[R.score, R.id_max] = max(R.scores);
R.delta = R.deltas(R.id_max);
if R.score >= P.s_thr
    R.id = R.id_max;
else
    R.id = 0;
end
end

function R = demo()
% Un extrait du morceau B doit être reconnu, un morceau absent rejeté.
P = params_defaut();
morceaux = arrayfun(@(g) morceau_synthetique(30, P.Fe, g), 1:3, 'UniformOutput', false);
INDEX = construire_index(morceaux, P, {'A', 'B', 'C'});

debut = 81234;                               % exprès pas un multiple de H
R = identifier(morceaux{2}(debut:debut + P.Tq*P.Fe - 1), INDEX, P);
fprintf('identifier : extrait de B à %.2f s -> morceau %d, score %d, position %.2f s\n', ...
    (debut - 1) / P.Fe, R.id, R.score, R.delta * P.H / P.Fe);

R2 = identifier(morceau_synthetique(P.Tq, P.Fe, 99), INDEX, P);
fprintf('  morceau absent -> %d (0 = inconnu), score %d\n', R2.id, R2.score);

d = R.app(R.app(:, 1) == R.id_max, 2);
[u, ~, ic] = unique(d);
figure('Name', 'identifier');
stem(u, accumarray(ic, 1), 'Marker', 'none');
xlabel('\delta (trames)');  ylabel('votes');  title('Histogramme des \delta : un pic net');
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
