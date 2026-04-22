#!/bin/bash
echo "🏠 House AI Backend Setup"
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
echo ""
echo "✅ Setup complete! Run with: python app.py"
echo "Backend runs on http://0.0.0.0:5000"
