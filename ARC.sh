
#!/bin/bash
set -e

DISK="/dev/sda"

echo "=== Arch Linux auto install ==="

# 1. Partycjonowanie
parted -s $DISK mklabel gpt

# EFI 512MB
parted -s $DISK mkpart ESP fat32 1MiB 513MiB
parted -s $DISK set 1 esp on

# Swap 8GB
parted -s $DISK mkpart primary linux-swap 513MiB 8705MiB

# Root
parted -s $DISK mkpart primary ext4 8705MiB 100%

EFI="${DISK}1"
SWAP="${DISK}2"
ROOT="${DISK}3"

# 2 Formatowanie
mkfs.fat -F32 $EFI
mkswap $SWAP
mkfs.ext4 $ROOT

# 3 Montowanie
mount $ROOT /mnt
mount --mkdir $EFI /mnt/boot
swapon $SWAP

# 4 Instalacja systemu
pacstrap /mnt base linux linux-firmware \
  networkmanager sudo grub efibootmgr \
  nano git hyprland kitty firefox rofi sddm

# 5 Fstab
genfstab -U /mnt >> /mnt/etc/fstab

# 6 Konfiguracja systemu
arch-chroot /mnt /bin/bash <<EOF

ln -sf /usr/share/zoneinfo/Europe/Warsaw /etc/localtime
hwclock --systohc

echo "pl_PL.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
echo "KEYMAP=pl" > /etc/vconsole.conf

echo "Piotr" > /etc/hostname

# Root password
echo "Ustaw hasło roota:"
passwd

# User
useradd -m -G wheel -s /bin/bash user
echo "Ustaw hasło użytkownika:"
passwd user

echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers

systemctl enable NetworkManager
systemctl enable sddm

grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=ARCH
grub-mkconfig -o /boot/grub/grub.cfg

EOF

echo "=== Instalacja zakończona ==="
reboot