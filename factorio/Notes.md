# [factorio](https://gist.github.com/othyn/e1287fd937c1e267cdbcef07227ed48c)



wget -O factorio_headless.tar.gz https://factorio.com/get-download/stable/headless/linux64
cd /opt


sudo tar -xf ~/factorio_headless.tar.gz
rm ~/factorio_headless.tar.gz
sudo mkdir /opt/factorio/mods
sudo mkdir /opt/factorio/saves

sudo adduser --disabled-login --no-create-home --gecos factorio factorio

sudo chown -R factorio:factorio /opt/factorio

sudo nano /etc/systemd/system/factorio.service

```[Unit]
Description=Factorio Headless Server

[Service]
Type=simple
User=factorio
ExecStart=/opt/factorio/bin/x64/factorio --start-server-load-latest server-settings /opt/factorio/data/server-settings.json
```


### on localhost 
%appdata%\Factorio
cmd
rclone copy mods msdrive:saves/factorio/mods
rclone copy saves msdrive:saves/factorio/saves

### on remote:
sudo rclone copy o:saves/factorio/mods /opt/factorio/mods/
sudo rclone copy o:saves/factorio/saves /opt/factorio/saves/
Load server-settings:
sudo rclone copy o:saves/factorio/data/server-settings.json /opt/data/server-settings.json


## Docker
[link](https://github.com/factoriotools/factorio-docker/tree/master)
```
docker run -d -p 34197:34197/udp -e UPDATE_MODS_ON_START=false -v C:/temp/fun_stuff/factorio/files:/factorio --name factorio --restart=unless-stopped factoriotools/factorio:1.1.107
```

>hint: 
>A mod manager különbözik ezen az imigen és a kliensen a modderek néha furcsaságokat csinálnak... Always make sure to use the same image version as the client, if the image does not load the mods correctly just copy and paste them from the client's mods folder and disable update. [source](c)



docker run --name starbound -p 21025:21025 -v C:/temp/fun_stuff/starbound/files:/starbound morgyn/starbound
docker run --detach --name starbound --publish 21025:21025/tcp hetsh/starbound --mount type=bind,source=C:/temp/fun_stuff/starbound/files,target=/starbound


