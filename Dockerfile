FROM nginx:alpine

# シンプルな検証用ファイルを追加
RUN echo "Hello Artifact Registry Attestation!" > /usr/share/nginx/html/index.html
