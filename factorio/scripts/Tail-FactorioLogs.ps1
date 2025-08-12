# Tail last logs and follow
$compose = "$PSScriptRoot\..\docker-compose.yml"
docker compose -f $compose logs --no-color --tail 200 -f
