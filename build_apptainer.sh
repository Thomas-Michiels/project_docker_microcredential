#!/bin/bash
#SBATCH --job-name=apptainer_project
#SBATCH --output=logs/slurm-%x-%j.out
#SBATCH --error=logs/slurm-%x-%j.err
#SBATCH --time=00:30:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G


# ---- settings ---------------------------------------------------------------
DOCKERHUB_USER="thomasmichi"
IMAGE="docker://${DOCKERHUB_USER}/iris-train:1.0"

WORKDIR_SCRATCH="/scratch/gent/vo/001/gvo00101/vsc46293/docker_microcredential"
SIF="${WORKDIR_SCRATCH}/iris-train_1.0.sif"
MODEL_DIR="${WORKDIR_SCRATCH}/models"

export APPTAINER_CACHEDIR="/tmp/${USER}/apptainer/cache"
export APPTAINER_TMPDIR="/tmp/${USER}/apptainer/tmpdir"
mkdir -p "${APPTAINER_CACHEDIR}" "${APPTAINER_TMPDIR}" "${WORKDIR_SCRATCH}" "${MODEL_DIR}"

apptainer build --force "${SIF}" "${IMAGE}"
ls -lh "${SIF}"

apptainer run --cleanenv --bind "${MODEL_DIR}:/app/models" "${SIF}"
ls -lh "${MODEL_DIR}/iris_model.pkl"

apptainer exec --cleanenv --bind "${MODEL_DIR}:/app/models" "${SIF}" \
    python -c "import joblib, sklearn; m = joblib.load('/app/models/iris_model.pkl'); \
print('scikit-learn', sklearn.__version__); \
print('[5.1, 3.5, 1.4, 0.2] ->', m.predict([[5.1, 3.5, 1.4, 0.2]])); \
print('[6.7, 3.0, 5.2, 2.3] ->', m.predict([[6.7, 3.0, 5.2, 2.3]]))"

rm -rf "/tmp/${USER}/apptainer"

echo "=== Done: $(date) ==="
