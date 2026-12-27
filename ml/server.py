from pathlib import Path
from flask import Flask, request, jsonify
import joblib, math
app=Flask(__name__)
path=Path(__file__).with_name('model.joblib')
# Load only artifacts generated locally by train.py; never load untrusted joblib.
artifact=joblib.load(path) if path.exists() else None
@app.get('/health')
def health(): return jsonify(ready=artifact is not None, demo=artifact['demo'] if artifact else None)
@app.post('/predict')
def predict():
    if not artifact: return jsonify(error='Model belum dilatih'),503
    try:
        d=request.get_json(); w=float(d['water_cm']); r=float(d['rain_mm'])
        if not (math.isfinite(w) and math.isfinite(r) and 0<=w<=2000 and 0<=r<=1000): raise ValueError()
    except (KeyError,ValueError,TypeError): return jsonify(error='Data tidak valid'),422
    risk=str(artifact['model'].predict([[w,r]])[0])
    return jsonify(risk=risk,model=artifact['version'],demo=artifact['demo'])
if __name__=='__main__': app.run(host='127.0.0.1',port=5050,debug=False)
