#!/usr/bin/env bash
set -Eeuo pipefail

URL='https://github.com/andreimaster399/DebManager/raw/refs/heads/main/assets/deb-manager_1.0.0_all.deb'
TITLE='Установка DEB Manager'

if ! command -v zenity >/dev/null || ! command -v pkexec >/dev/null || ! command -v dpkg-deb >/dev/null; then
  printf 'Нужны zenity, pkexec и dpkg-deb.\n' >&2
  exit 1
fi
if ! command -v curl >/dev/null && ! command -v wget >/dev/null; then
  zenity --error --title="$TITLE" --text='Для загрузки нужен curl или wget.'
  exit 1
fi
if ! zenity --question --title="$TITLE" --width=380 \
  --text='Скачать DEB Manager с GitHub и установить его?'; then
  exit 0
fi

install_dir="$(mktemp -d)"
chmod 0755 "$install_dir"
trap 'rm -rf "$install_dir"' EXIT
package_file="$install_dir/deb-manager_1.0.0_all.deb"

if command -v curl >/dev/null; then
  if ! curl --fail --location --silent --show-error --retry 2 --max-time 180 \
      --output "$package_file" "$URL"; then
    zenity --error --title="$TITLE" --text='Не удалось скачать пакет с GitHub.'
    exit 1
  fi
else
  if ! wget --quiet --timeout=180 --tries=3 --output-document="$package_file" "$URL"; then
    zenity --error --title="$TITLE" --text='Не удалось скачать пакет с GitHub.'
    exit 1
  fi
fi
chmod 0644 "$package_file"

if [[ "$(dpkg-deb --field "$package_file" Package 2>/dev/null || true)" != 'deb-manager' ]] ||
   [[ "$(dpkg-deb --field "$package_file" Version 2>/dev/null || true)" != '1.0.0' ]] ||
   [[ "$(dpkg-deb --field "$package_file" Architecture 2>/dev/null || true)" != 'all' ]]; then
  zenity --error --title="$TITLE" --text='Загруженный файл не является ожидаемым пакетом DEB Manager 1.0.0.'
  exit 1
fi

log_file="$install_dir/install.log"
if pkexec /usr/bin/apt-get install -y -- "$package_file" >"$log_file" 2>&1; then
  zenity --info --title="$TITLE" --text='DEB Manager установлен. Найдите «Менеджер DEB» в меню приложений.'
else
  result=$?
  if [[ "$result" == 126 ]]; then
    zenity --warning --title="$TITLE" --text='Запрос прав администратора отменён.'
  else
    zenity --error --title="$TITLE" --width=420 \
      --text="Не удалось установить пакет. Код ошибки: $result.\n\n$(tail -n 12 "$log_file")"
  fi
  exit "$result"
fi
