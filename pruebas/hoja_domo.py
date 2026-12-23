import cv2, numpy as np, sys, glob
f=sorted(glob.glob(sys.argv[1]+'/*.png')); a=[cv2.resize(cv2.imread(x),(800,360),interpolation=cv2.INTER_AREA) for x in f]
while len(a)%2: a.append(np.full_like(a[0],255))
cv2.imwrite(sys.argv[2],np.vstack([np.hstack(a[i:i+2]) for i in range(0,len(a),2)]),[1,90])
