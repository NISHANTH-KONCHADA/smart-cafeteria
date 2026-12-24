#!/bin/bash

# Define the virtual environment directory
VENV_DIR="venv"

# Check if venv exists
if [ ! -d "$VENV_DIR" ]; then
    echo "❌ Virtual environment not found at ./$VENV_DIR"
    echo "Please create it using: python3 -m venv $VENV_DIR"
    exit 1
fi

# Activate the virtual environment
source "$VENV_DIR/bin/activate"

# Verify environment and dependencies
python3 check_env.py
if [ $? -ne 0 ]; then
    echo "❌ Environment check failed. Aborting startup."
    exit 1
fi

# Start the server
echo "🚀 Starting server..."
"$VENV_DIR/bin/python" -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
