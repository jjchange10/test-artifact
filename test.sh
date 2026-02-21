export PROJECT_ID="homestudio-01"
export REGION="asia-northeast1"
export REPO_NAME="test"
export SA_NAME="github-actions-sa"
export POOL_NAME="github-actions-pool"
export PROVIDER_NAME="github-actions-provider"
# ⚠️ ここをご自身のGitHubリポジトリ名に変更してください (例: koseryouta/artifact-veriry)
export GITHUB_REPO="jjchange10/test-artifact"

gcloud config set project $PROJECT_ID

# 1. Artifact Registryリポジトリ作成 (未作成の場合)
gcloud artifacts repositories create $REPO_NAME \
    --repository-format=docker \
    --location=$REGION || true

# 2. Service Account作成
gcloud iam service-accounts create $SA_NAME \
    --display-name="GitHub Actions Service Account"

export SA_EMAIL="${SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

# 3. Artifact Registry への書き込み権限を付与
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/artifactregistry.writer"

# 4. Workload Identity Pool の作成
gcloud iam workload-identity-pools create $POOL_NAME \
    --location="global" \
    --display-name="GitHub Actions Pool"

export POOL_ID=$(gcloud iam workload-identity-pools describe $POOL_NAME \
    --location="global" --format="value(name)")

# 5. Workload Identity Provider の作成
gcloud iam workload-identity-pools providers create-oidc $PROVIDER_NAME \
    --location="global" \
    --workload-identity-pool=$POOL_NAME \
    --display-name="GitHub Actions Provider" \
    --issuer-uri="https://token.actions.githubusercontent.com" \
    --attribute-mapping="google.subject=assertion.sub,attribute.actor=assertion.actor,attribute.repository=assertion.repository" \
    --attribute-condition="assertion.repository == '${GITHUB_REPO}'"

# 6. Service AccountとWIFの紐付け (対象のGitHubリポジトリからのアクセスのみ許可)
gcloud iam service-accounts add-iam-policy-binding $SA_EMAIL \
    --role="roles/iam.workloadIdentityUser" \
    --member="principalSet://iam.googleapis.com/${POOL_ID}/attribute.repository/${GITHUB_REPO}"

# 7. (重要) GitHub Actions設定用の Provider 名を出力
echo "以下の値を GitHub Actions 用にメモしてください"
gcloud iam workload-identity-pools providers describe $PROVIDER_NAME \
  --location="global" \
  --workload-identity-pool=$POOL_NAME \
  --format="value(name)"
echo "Service Account Email: $SA_EMAIL"
