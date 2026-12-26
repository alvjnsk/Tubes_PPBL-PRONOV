"""Train a Random Forest on labeled CSV, or explicitly synthetic demo data."""
import argparse, csv, random, json
from pathlib import Path
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report, confusion_matrix
import joblib

p=argparse.ArgumentParser(); g=p.add_mutually_exclusive_group(required=True); g.add_argument('--csv'); g.add_argument('--demo',action='store_true'); args=p.parse_args()
labels=['Aman','Siaga','Bahaya']; X=[]; y=[]
if args.demo:
    rng=random.Random(42)
    for _ in range(900):
        w=rng.uniform(0,180); r=rng.uniform(0,100)
        # Fabricated labels solely for integration testing; not safety thresholds.
        score=w+0.3*r
        X.append([w,r]); y.append('Aman' if score<55 else 'Siaga' if score<110 else 'Bahaya')
else:
    with open(args.csv,encoding='utf-8-sig',newline='') as f:
        for row in csv.DictReader(f):
            w,r=float(row['water_cm']),float(row['rain_mm']); label=row['risk'].strip()
            if not (0<=w<=2000 and 0<=r<=1000 and label in labels): raise ValueError('Data/label tidak valid')
            X.append([w,r]); y.append(label)
if any(y.count(l)<5 for l in labels): raise ValueError('Minimal 5 contoh setiap kelas untuk split demo; data riset perlu lebih banyak.')
Xtr,Xte,ytr,yte=train_test_split(X,y,test_size=.25,random_state=42,stratify=y)
model=RandomForestClassifier(n_estimators=150,random_state=42,class_weight='balanced'); model.fit(Xtr,ytr); pred=model.predict(Xte)
root=Path(__file__).parent
report={'demo':args.demo,'n_train':len(ytr),'n_test':len(yte),'report':classification_report(yte,pred,labels=labels,output_dict=True,zero_division=0),'confusion_matrix':confusion_matrix(yte,pred,labels=labels).tolist(),'label_order':labels}
(root/'metrics.json').write_text(json.dumps(report,indent=2)); joblib.dump({'model':model,'demo':args.demo,'version':'random-forest-demo-v1' if args.demo else 'random-forest-csv-v1'},root/'model.joblib')
print(json.dumps(report,indent=2)); print('SIMULASI ONLY' if args.demo else 'Validasi penelitian independen masih diperlukan')
