function V = evaluer_variante(P, signauxBase, signauxHors, degrader, Tq, graine)
%EVALUER_VARIANTE  TBD et TFD pour un jeu de réglages donné (sert pour γf et F, Q4).
%   V = evaluer_variante(P, signauxBase, signauxHors, degrader, Tq, graine)
%
%   On reconstruit l'index avec P, puis on évalue 2 requêtes par morceau de la
%   base et 1 par morceau hors base. degrader(y) abîme chaque requête (à 8 kHz).
%   Le seuil est recalibré à chaque fois (une négative sur deux), car changer
%   γf ou F change aussi les scores des mauvais morceaux.
%   V : s_thr, TBD, TFD, nEntrees, nClesRequete, scoreMedian.

rs = RandStream('mt19937ar', 'Seed', graine);
INDEX = construire_index(signauxBase, P);
nB = numel(signauxBase);
nH = numel(signauxHors);
nq = round(Tq * P.Fe);

idVrai = [repelem((1:nB)', 2); zeros(nH, 1)];
req = struct('y', cell(2*nB + nH, 1), 'id_vrai', num2cell(idVrai));
for i = 1:numel(req)
    if i <= 2*nB
        x = signauxBase{idVrai(i)};
    else
        x = signauxHors{i - 2*nB};
    end
    d = randi(rs, numel(x) - nq + 1);
    req(i).y = degrader(x(d:d + nq - 1));
end
res = evaluer(INDEX, req, P);

neg = find(res.id_vrai == 0);
calib = false(height(res), 1);
calib(neg(1:2:end)) = true;
V.s_thr = calibrer_seuil(res.score(calib));
T = taux_detection(res(~calib, :), V.s_thr);
V.TBD = T.TBD;
V.TFD = T.TFD;
V.nEntrees = numel(INDEX.cle);
V.scoreMedian = median(res.score(res.id_vrai > 0));
nCles = zeros(numel(req), 1);
for i = 1:numel(req)
    nCles(i) = size(empreintes_signal(req(i).y, P), 1);
end
V.nClesRequete = median(nCles);
end
