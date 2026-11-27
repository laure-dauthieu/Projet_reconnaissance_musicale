function s_thr = calibrer_seuil(scoresNeg, marge)
%CALIBRER_SEUIL  Seuil de décision fixé sur des requêtes négatives (Q5).
%   s_thr = calibrer_seuil(scoresNeg)          marge = 1,5
%   s_thr = calibrer_seuil(scoresNeg, marge)
%
%   s_thr = 1,5 x le plus fort score obtenu par une requête négative.
%   Les mauvais morceaux font 10 à 25, les bons plusieurs centaines : la marge
%   laisse de la place pour des négatives qu'on n'a pas vues. Le TFD doit
%   ensuite se mesurer sur d'autres négatives que celles-ci.

if nargin < 2, marge = 1.5; end
s_thr = ceil(marge * max(scoresNeg));
end
