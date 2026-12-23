import cv2, numpy as np, sys
D=sys.argv[1]+'/'; O=sys.argv[2]; g=lambda n:cv2.imread(D+n+'.png'); r=lambda x,k:cv2.resize(x,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
cv2.imwrite(O+'1.jpg',np.hstack([r(g(n),.6) for n in ('frente','tres','lado','espalda','der')]),[1,92])
cv2.imwrite(O+'2.jpg',np.hstack([r(g(n),.8) for n in ('cara','cadera','nuca')]),[1,92])
cv2.imwrite(O+'3.jpg',np.hstack([r(g(n),.6) for n in ('anda','trota','corre','corre2')]),[1,92])
