function E = generer_empreintes(pics, P)
%GENERER_EMPREINTES  Étape 4 : on associe les pics deux à deux pour former les clés.
%   E = generer_empreintes(pics, P)    pics = [m, k] triés par trame ; E = [cle, m1]
%   generer_empreintes()               petite démo
%
%   Chaque ancre (m1,k1) est reliée à ses F premières cibles (m2,k2) situées
%   entre dm_min et dm_max trames plus loin, et à moins de dk_max canaux.
%   La clé code (classe de k1, classe de k2, Δm) en un seul entier :
%       u = (q1*Nf + q2)*Nt + (Δm - dm_min),  avec q = floor((k-1)/gamma_f)
%   m1 n'est pas dans la clé : on le garde à côté pour l'alignement.

if nargin == 0, E = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

m = pics(:, 1);
k = pics(:, 2);
q = floor((k - 1) / P.gamma_f);
n = numel(m);

cles = zeros(n * P.F, 1);
m1s  = zeros(n * P.F, 1);
nE = 0;
j0 = 1;                       % premier pic assez loin de l'ancre (les pics sont triés par trame)
for i = 1:n
    while j0 <= n && m(j0) < m(i) + P.dm_min
        j0 = j0 + 1;
    end
    j = j0;
    nCibles = 0;
    while j <= n && m(j) <= m(i) + P.dm_max && nCibles < P.F
        if abs(k(j) - k(i)) <= P.dk_max
            nE = nE + 1;
            nCibles = nCibles + 1;
            cles(nE) = (q(i)*P.Nf + q(j))*P.Nt + (m(j) - m(i) - P.dm_min);
            m1s(nE)  = m(i);
        end
        j = j + 1;
    end
end

E = [cles(1:nE), m1s(1:nE)];
end

function E = demo()
P = params_defaut();
x = morceau_synthetique(8, P.Fe, 1);
pics = detection_pics(calcul_spectrogramme(x, P), P);
E = generer_empreintes(pics, P);
fprintf('generer_empreintes : %d pics -> %d clés (F = %d)\n', size(pics, 1), size(E, 1), P.F);
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
