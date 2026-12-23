# Installed for Debian login and interactive shells.
if [ -r /srv/virelia/configs/shell.sh ]; then
    . /srv/virelia/configs/shell.sh
fi
vproxy() {
    sudo bash /home/loevc/workspace/Virelia/scripts/proxy/manage.sh "$@" || return $?
    . /srv/virelia/configs/shell.sh
}
