%EVALUER_ENREGISTREMENTS  TBD et TFD sur les prises faites au micro en salle.
%   À lancer après enregistrer_salle.
%
%   Chaque prise est identifiée sur ses 5 premières secondes, ses 10 premières,
%   puis en entier. On note aussi si le meilleur candidat était le bon, même
%   quand il reste sous le seuil.
%
%   Résultats : resultats/enregistrements.csv (une ligne par prise) et
%   resultats/enregistrements_synthese.csv (par distance et par durée).

clear;
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'eval'));
P = parametres();
load(fullfile(racine, 'cache', 'base.mat'), 'base');
load(fullfile(racine, 'cache', 'index_base.mat'), 'INDEX');

fichiers = dir(fullfile(racine, 'data', 'enregistrements', 'micro_*.wav'));
if isempty(fichiers)
    error('Aucune prise dans data/enregistrements/ : lancer enregistrer_salle d''abord.');
end

L = {};
for i = 1:numel(fichiers)
    jetons = regexp(fichiers(i).name, '^micro_(\d+)_(.+)\.wav$', 'tokens', 'once');
    id = str2double(jetons{1});
    distance = string(jetons{2});
    idVrai = find(base.id == id);
    if isempty(idVrai), idVrai = 0; end
    [y, fe] = audioread(fullfile(fichiers(i).folder, fichiers(i).name));
    x = pretraitement(y, P, fe);
    durees = ["5 s", "10 s", "prise entière"];
    for d = 1:3
        Tq = ternaire(d < 3, 5 * d, numel(x) / P.Fe);
        q = x(1:min(end, round(Tq * P.Fe)));
        R = identifier(q, INDEX, P);
        reponse = R.id;                                   % 0 = « inconnu »
        if idVrai > 0
            if reponse == idVrai, issue = "bonne détection";
            elseif reponse == 0,  issue = "non-détection";
            else,                 issue = "confusion"; end
        else
            if reponse == 0, issue = "rejet correct"; else, issue = "fausse détection"; end
        end
        L(end+1, :) = {id, distance, idVrai > 0, durees(d), round(Tq, 1), R.score, reponse, ...
            idVrai > 0 && R.id_max == idVrai, issue}; %#ok<SAGROW>
    end
end
T = cell2table(L, 'VariableNames', {'id', 'distance', 'positive', 'requete', 'Tq', 'score', ...
    'reponse', 'meilleur_correct', 'issue'});
writetable(T, fullfile(racine, 'resultats', 'enregistrements.csv'));

% Synthèse par distance et par durée (5 s, 10 s, prise entière)
T.ordre = 1 * (T.requete == "5 s") + 2 * (T.requete == "10 s") + 3 * (T.requete == "prise entière");
G = findgroups(T.distance, T.ordre);
S = table();
for g = unique(G)'
    t = T(G == g, :);
    pos = t.positive;  neg = ~pos;
    S = [S; table(t.distance(1), t.requete(1), P.s_thr, ...
        sum(pos), mean(t.issue(pos) == "bonne détection"), mean(t.meilleur_correct(pos)), ...
        mean(t.issue(pos) == "confusion"), sum(neg), mean(t.issue(neg) == "fausse détection"), ...
        median(t.score(pos)), max([t.score(neg); 0]), ...
        'VariableNames', {'distance', 'Tq', 's_thr', 'N_pos', 'TBD', 'meilleur_correct', 'confusion', ...
        'N_neg', 'TFD', 'score_median_pos', 'score_max_neg'})]; %#ok<AGROW>
end
writetable(S, fullfile(racine, 'resultats', 'enregistrements_synthese.csv'));
disp(S);

function s = ternaire(c, a, b)
if c, s = a; else, s = b; end
end
