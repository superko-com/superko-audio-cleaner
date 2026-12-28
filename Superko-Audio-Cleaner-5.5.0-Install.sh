#!/bin/bash
set -euo pipefail
umask 077
share="$HOME/.local/share"
old="$share/superko-audio-cleaner-v5"
new="$old"
base="$HOME/Superko-Audio-Cleaner"
desktop="$share/applications/superko-audio-cleaner-v5.desktop"
export MAMBA_ROOT_PREFIX="$HOME/micromamba"
mm="$HOME/.local/bin/micromamba"
die(){ echo "$*" >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || die 'This installer supports x86_64 Ubuntu only.'
[[ $EUID != 0 ]] || die 'Run as your normal user, not root.'
mkdir -p "$HOME/.local/bin" "$share"
backup=$(mktemp -d "$HOME/Superko-backup-$(date +%Y%m%d-%H%M%S)-XXXXXX")
echo "Záloha: $backup"
if [[ -d "$old" ]]; then cp -a "$old" "$backup/"; fi
for path in "$desktop" "$base"/settings_v5*.json; do
 if [[ -e "$path" ]]; then cp -a "$path" "$backup/"; fi
done
mkdir -p "$base/logs" "$share/applications"
stage=$(mktemp -d "$share/.superko-stage-XXXXXX")
trap 'if [[ -n "${stage:-}" && "$stage" == "$share"/.superko-stage-* ]]; then rm -rf -- "$stage"; fi' EXIT

cli="$HOME/.local/bin/superko-audio-cleaner-v5"
if [[ -e "$cli" ]]; then cp -a "$cli" "$backup/cli"; fi
export MFA_ROOT_DIR="$HOME/Documents/MFA"
sudo apt-get update
sudo apt-get install -y ffmpeg python3-gi gir1.2-gtk-3.0 curl ca-certificates bzip2 tar xdg-utils
fetch(){
 curl -fsSL --retry 3 "$1" -o "$stage/download"
 echo "$2  download" | cat > "$stage/test_pauses.py" <<'SUPERKO_FILE_END'
import unittest
import numpy as np
from test_audio import Tests as Base
from worker import quiet_core

class Cases(unittest.TestCase):
    def test_noise(self):
        self.assertEqual(Base.example(self,1.1,6.9,.0006)[2:],(1,0))
    setUp=Base.setUp
    def test_noisy_speech(self):
        signal = .005*np.sin(np.arange(44100)*2*np.pi*220/44100)
        self.assertIsNone(quiet_core(signal[:,None],44100,4410))
    def test_stereo(self):
        z=np.zeros((44100,2))
        z[:,1]=.2
        self.assertIsNone(quiet_core(z,44100,4410))
SUPERKO_FILE_END
(cd "$stage" && sha256sum -c -)
}
if [[ ! -x "$mm" ]]; then
 fetch https://micro.mamba.pm/api/micromamba/linux-64/2.10.0 9a97976244929bbae28fb1fae504e74a3e7e6d1932870e3a03321f01b7fbd07b
 tar -xOf "$stage/download" -j bin/micromamba > "$stage/mm"
 install -m755 "$stage/mm" "$mm"
 rm "$stage/mm"
fi
cat > "$stage/linux-64.lock" <<'LOCK'
@EXPLICIT
https://conda.anaconda.org/conda-forge/linux-64/_openmp_mutex-4.5-20_gnu.conda#1dd3fffd892081df9726d7eb7e0dea6198962ba775bd88842135a4ddb4deb3c9
https://conda.anaconda.org/conda-forge/linux-64/alsa-lib-1.2.16.1-h7cc23a3_1.conda#a35bddac04be093769e81814465a537961c6ed0f8d3cc23d6dce6ecdfaf71821
https://conda.anaconda.org/conda-forge/linux-64/aom-3.14.1-pl5321h57e6904_2.conda#bcfe516fdebf4503ab10c7968ee880774ce1adee6e055738ca53c81745cfdd58
https://conda.anaconda.org/conda-forge/linux-64/at-spi2-atk-2.38.0-h0630a04_3.tar.bz2#26ab9386e80bf196e51ebe005da77d57decf6d989b4f34d96130560bc133479c
https://conda.anaconda.org/conda-forge/linux-64/at-spi2-core-2.40.3-h0630a04_0.tar.bz2#c4f9b66bd94c40d8f1ce1fad2d8b46534bdefda0c86e3337b28f6c25779f258d
https://conda.anaconda.org/conda-forge/linux-64/atk-1.0-2.38.0-hc5c8e38_5.conda#96a3628f6529ec2218945240c1808ad9bddd1483b1ff63d8aeb761b0538c1cd5
https://conda.anaconda.org/conda-forge/linux-64/baumwelch-0.3.11-hb700be7_1.conda#1c9e1f30ef5ebb952d0f531d5862a13c06dd3f92d5c643f675bf29b7eb00d9d9
https://conda.anaconda.org/conda-forge/linux-64/brotli-1.2.1-h505cf86_1.conda#798c1c548204219c36741e061a1bac3db9345b2b5be4530bf78bdd039a781f94
https://conda.anaconda.org/conda-forge/linux-64/brotli-bin-1.2.1-h9908984_1.conda#82f68eb05f5e66ade5af8c38079cd16a24c22abeb2fa9329cdbb192bb42de9ab
https://conda.anaconda.org/conda-forge/linux-64/bzip2-1.0.8-hda65f42_10.conda#1a0d382c515ebf55f8ee1f38c8b81bc95af5c2acc42ad53b66bc5df932032f96
https://conda.anaconda.org/conda-forge/linux-64/cairo-1.18.6-h3c89d7e_0.conda#5d0efc6f9981468aca72897460d9b2d17b74dff72787f20a9d2330e214064515
https://conda.anaconda.org/conda-forge/linux-64/cffi-2.1.1-py314h8d76f0c_4.conda#c7688cee9e9b19c27bba2c3eec6f1c8d91be50c37896bec105620e42f0e0951a
https://conda.anaconda.org/conda-forge/linux-64/charset-normalizer-3.5.3-h1114479_0.conda#c8ecd41f15993ddc8a41612403f7df7506aa23993064beb29bcba9403eb853cf
https://conda.anaconda.org/conda-forge/linux-64/contourpy-1.4.0-py314h5383ef5_3.conda#ad6e1efa44da36f823538e952ef21e7d610cbbd5d2b3a270796d32a5404480da
https://conda.anaconda.org/conda-forge/linux-64/cyrus-sasl-2.1.28-h33492a9_2.conda#67b2cde024e570dca31bbc9a7b3570da08e11416a7d64f04292e9fe8a38f2093
https://conda.anaconda.org/conda-forge/linux-64/dav1d-1.2.1-hd590300_0.conda#22053a5842ca8ee1cf8e1a817138cdb5e647eb2c46979f84153f6ad7bde73020
https://conda.anaconda.org/conda-forge/linux-64/dbus-1.16.2-he8c428d_2.conda#87a0a42d4ccc527597eff3234509dfb03e0d9bf67d5e2b6fc758e2ef389d8abe
https://conda.anaconda.org/conda-forge/linux-64/epoxy-1.5.10-hb03c661_2.conda#a5b51e491fec22bcc1765f5b2c8fff8a97428e9a5a7ee6730095fb9d091b0747
https://conda.anaconda.org/conda-forge/linux-64/ffmpeg-9.0.0-gpl_h95e667c_900.conda#6cd7e0f7ae87f773b004888d5d1ca569e9c0e260e69faf014cb19f1b983ca706
https://conda.anaconda.org/conda-forge/linux-64/fontconfig-2.18.4-h4db4eae_0.conda#0bc4c652727b3f9002d6a04c58823a3afc48ecd8c09b1ce5b2760bb5978d192e
https://conda.anaconda.org/conda-forge/linux-64/fonttools-4.69.1-py314h93e9acf_1.conda#769c924418b6969d956ab4fa4a5f352ca3cbd869b0096cb5d5c4ddd0bc865501
https://conda.anaconda.org/conda-forge/linux-64/freetype-2.15.0-ha770c72_0.conda#bd4790c10285fcef01639075cce78e601dd815e26ecb87ea01f6e6f3f51da800
https://conda.anaconda.org/conda-forge/linux-64/fribidi-1.0.18-h7cc23a3_0.conda#6cabdf62dad4973ef0fe8b0d80c4b5b5d76ac9249da91f26f663cb44acdcc6a1
https://conda.anaconda.org/conda-forge/linux-64/gdk-pixbuf-2.44.8-he37c42e_4.conda#aab954771c322e156de5dde28a253df590f80fdc4dab699358a3d07a565b5e1c
https://conda.anaconda.org/conda-forge/linux-64/glib-tools-2.90.2-hd6da7f6_0.conda#e2df6617f173ee0091c9ca40cd6bcc461525b3802ca3af84cab8eb4bd7255146
https://conda.anaconda.org/conda-forge/linux-64/glslang-16.7.0-h980caa0_0.conda#679bb66ae89926bf34f50e17293e96cfef3e12626cf45a9a4833af2f6461d534
https://conda.anaconda.org/conda-forge/linux-64/gmp-6.3.0-hfd2156b_3.conda#f36c336efc874f346a53a9011f67e997f9faac505562cc18c13b6d399cfe61c7
https://conda.anaconda.org/conda-forge/linux-64/graphite2-1.3.15-h54a6638_1.conda#7fa3b6a9c081fa3e545573152a788d061a0a0ba57df7251cc0f4f75225fc93e7
https://conda.anaconda.org/conda-forge/linux-64/graphviz-14.1.2-h8b86629_0.conda#48d4aae8d2f7dd038b8c2b6a1b68b7bca13fa6b374b78c09fcc0757fa21234a1
https://conda.anaconda.org/conda-forge/linux-64/gtk3-3.24.52-ha5ea40c_0.conda#c6bb4f06331bcb0a566d84e0f0fad7af4b9035a03b13e2d5ecfaf13be57e6e10
https://conda.anaconda.org/conda-forge/linux-64/gts-0.7.6-hc66887a_5.conda#24907ad91cafc130b1b785ad57eb970f7c9c0a45e39f37ce8489405517d4d430
https://conda.anaconda.org/conda-forge/linux-64/harfbuzz-15.0.0-ha770c72_0.conda#66e49a0888ad60b69766c8a82a4c5b8be0000b1b0d595710ffaba079fd717e5e
https://conda.anaconda.org/conda-forge/linux-64/hdbscan-0.8.44-py314h12ceea2_1.conda#7b665f01893ef058aef3faddea950f28ff39d76fc318fdbcf6e9ab8ad2696ff8
https://conda.anaconda.org/conda-forge/linux-64/hf-xet-1.8.2-py311h30674b1_0.conda#ba5c25fe672bac229e5fcf1084479150824be35a00733fb210be2d2d68019e18
https://conda.anaconda.org/conda-forge/linux-64/hicolor-icon-theme-0.17-hfc2019e_4.conda#3eadfa497feb83b48e115383468d756b0637bdd3db7c93d8880c3a68e5f63c68
https://conda.anaconda.org/conda-forge/linux-64/icu-78.3-py310h44b86e0_2.conda#9f07834f0c546ab14d885ce0366285f61f44e326c0edd1fc63b8294e113ae432
https://conda.anaconda.org/conda-forge/linux-64/intel-gmmlib-22.10.2-h7148c6a_0.conda#a916de0f52de5ce16dc7869ca433dc420be55cae6a04592333ae9923545aa096
https://conda.anaconda.org/conda-forge/linux-64/intel-media-driver-26.1.6-hecca717_0.conda#7cbd7fda22db70c64af64c9173434a4ede58e4f220bda52a044e469aa94c65cb
https://conda.anaconda.org/conda-forge/linux-64/kaldi-5.5.1172-cpu_hff65b24_6.conda#446691d72bfdd0fde9d13c44347c5bab1a2e50fe12d28f7e0ec444130a417927
https://conda.anaconda.org/conda-forge/linux-64/kalpy-0.10.6-py314hb3b7642_0.conda#f80d11e39ca9d2aa078086e2ee72f4927f2ffc11da6ae8041aa78b865621efc9
https://conda.anaconda.org/conda-forge/linux-64/keyutils-1.6.3-h7cc23a3_1.conda#dd053c96dcb0dcfd59422aefea9d2fe937a190167f34fba7893ec1e10a7e8963
https://conda.anaconda.org/conda-forge/linux-64/kiwisolver-1.5.1-py314h5383ef5_5.conda#97a7e15d04d053f43152112ee2b893573206730252c6841f887773f3fa1a0b2e
https://conda.anaconda.org/conda-forge/linux-64/krb5-1.22.3-hcdfc7bb_1.conda#371de7877c5bd7298e7aa4c541b8d401166e142de7c21baef8b631e1c53647b5
https://conda.anaconda.org/conda-forge/linux-64/lame-3.100-h166bdaf_1003.tar.bz2#aad2a703b9d7b038c0f745b853c6bb5f122988fe1a7a096e0e606d9cbec4eaab
https://conda.anaconda.org/conda-forge/linux-64/lcms2-2.20-h9073bf1_0.conda#f19bd0697093c5ba8b459f02dd3d21c5d953dc49db185fdf7a159153f7e3b7fd
https://conda.anaconda.org/conda-forge/linux-64/ld_impl_linux-64-2.46.1-bootstrap_ha15bf96_3.conda#c3111ef2fcc5372d3c9fc36116f571107f7cd5de94a0f443a803fc037a5aeea7
https://conda.anaconda.org/conda-forge/linux-64/lerc-4.3.0-he78707d_0.conda#467aa52e9ba7a438f17944909e1904399eab863778ab501cf271e30cfa4bc6f3
https://conda.anaconda.org/conda-forge/linux-64/level-zero-1.37.0-h7148c6a_0.conda#d4681d6a263f6901443b1ee184fb1419688000805ca8da355cb30670292aa885
https://conda.anaconda.org/conda-forge/linux-64/libabseil-20260526.0-cxx17_hbb87c76_4.conda#f166aba5880bfca9c56d06b8d199049ec0e7dfa896880dff422055a5d471ef41
https://conda.anaconda.org/conda-forge/linux-64/libass-0.17.5-h3b6f6bf_1.conda#9de9aaf5e70265937a026d5f172c468ec4683e25bc0b2ddc641569b8d4a7f535
https://conda.anaconda.org/conda-forge/linux-64/libblas-3.11.0-12_h4a7cf45_openblas.conda#6a6263c3d4a484dbac4ae7a8191be5f868c0574bbc7faa42b258bb59dc6d5fa2
https://conda.anaconda.org/conda-forge/linux-64/libbrotlicommon-1.2.1-h39a168f_1.conda#c8e66e6987a9c604e4677cb044331039296b4824b0bab566d3ad0b6932eb613e
https://conda.anaconda.org/conda-forge/linux-64/libbrotlidec-1.2.1-ha411449_1.conda#1c405e036e77b5ebdb5aec61cc3b36741fee0c96fe4d12509df255302d3d5c68
https://conda.anaconda.org/conda-forge/linux-64/libbrotlienc-1.2.1-h018ffa1_1.conda#f4546e1adc9edd339edf19c602ea6e1fdad7b6e9317e891c3db69fdbdbf2c7d0
https://conda.anaconda.org/conda-forge/linux-64/libcap-2.78-h084b8d7_1.conda#8cb25174d6b6fac95d31e86cfe41faffc8ee9dacbf2bfd22e6c23377e8f338c1
https://conda.anaconda.org/conda-forge/linux-64/libcblas-3.11.0-12_h0358290_openblas.conda#8ea7d98b71e1200e2e4141c1813d6950e6acc917d220bbf54058390d252460f8
https://conda.anaconda.org/conda-forge/linux-64/libcups-2.3.3-h7a8fb5f_6.conda#205c4f19550f3647832ec44e35e6d93c8c206782bdd620c1d7cf66237580ff9c
https://conda.anaconda.org/conda-forge/linux-64/libdeflate-1.27-h3e2fecd_0.conda#2763640874e9a6b17ab691c079aef9a1e2ad12a22b3239b8e9c16f84675d5575
https://conda.anaconda.org/conda-forge/linux-64/libdovi-3.4.0-h39d0f39_1.conda#2b662358b456aab29e0c4b0e2b476d559fbc4639665cd32ebea66cc3f796fbd2
https://conda.anaconda.org/conda-forge/linux-64/libdrm-2.4.134-h7cc23a3_0.conda#670145ee5beb3babe4cf9870bd41a228542cc8df78a08c3c08f29cae8b6e57df
https://conda.anaconda.org/conda-forge/linux-64/libedit-3.1.20260512-pl5321h373387f_0.conda#45301f14f4eb66da57cfaf2d265f3eeee73f8b07e99614ee3afc5b26eea91126
https://conda.anaconda.org/conda-forge/linux-64/libegl-1.7.1-ha4b6fd6_0.conda#909d6507af4ed6740b9d8add26d7e22074b2ff2685d326b68940b5f3d65ec9c1
https://conda.anaconda.org/conda-forge/linux-64/libegl-devel-1.7.1-ha4b6fd6_0.conda#9093a685b4cdb14d7661768c6ea99249fa42979d108942cc2614dc2f950ccaa0
https://conda.anaconda.org/conda-forge/linux-64/libexpat-2.11.0-hd2095e1_0.conda#f81a13d80aa62aa6cba1ab54cce5262eea4f2a05979a0c35d0fe979f0ea94600
https://conda.anaconda.org/conda-forge/linux-64/libffi-3.7.0-h81df57d_1.conda#c8c7583ef063bc3c430f1d48298e5ad24f796a35c22ed5b14183325825a61106
https://conda.anaconda.org/conda-forge/linux-64/libflac-1.5.0-h83007cd_2.conda#b89e88afd85b90c75d970eff5a7a7a2521ae72bec59ca10e8b590735bc985103
https://conda.anaconda.org/conda-forge/linux-64/libfreetype-2.15.0-ha770c72_0.conda#e57e404fda60d34374eb7c7bce217af9d42c54c4cccfc7b37efceffa15bb8794
https://conda.anaconda.org/conda-forge/linux-64/libfreetype6-2.15.0-h5e6c136_0.conda#62c78e23a7493fb6552906b6fed459817a1185f54e98b461db061f1cfef918a5
https://conda.anaconda.org/conda-forge/linux-64/libgcc-16.2.0-ha9f2e26_8.conda#95d27d2942f5fc6e381bfd5e3113476aa67e92a79f74c482685fb423cc114618
https://conda.anaconda.org/conda-forge/linux-64/libgcc-ng-16.2.0-h69a702a_8.conda#d45c4de71f45a5b423c642c2e3ab0aea1d60979e8c0b18c89b93fa26d69df0ea
https://conda.anaconda.org/conda-forge/linux-64/libgd-2.3.3-h81cd2e5_13.conda#0963fd105367aec8ad2ceb3c828e55342a1ba4838fedbf1ee48fc28b1bd9fc7e
https://conda.anaconda.org/conda-forge/linux-64/libgfortran-16.2.0-h69a702a_8.conda#9c0ced9f3957d7ca8da2990e8245ec3ef2284f52e8ee8390736f0a5a838c4617
https://conda.anaconda.org/conda-forge/linux-64/libgfortran5-16.2.0-h6b99dfc_8.conda#e9a8cc72a0e8db37333c02db10a883b050d92e02b008b2902c1dcca2276048c1
https://conda.anaconda.org/conda-forge/linux-64/libgl-1.7.1-ha4b6fd6_0.conda#f99e802130f9abffe8bfd0d49a8a6aca4229facfb0ffab4778eb8a46678a814f
https://conda.anaconda.org/conda-forge/linux-64/libgl-devel-1.7.1-ha4b6fd6_0.conda#e75d118d94f7d9e10ec1c0ab805d71c449b71a275e152250288107ea7306f09b
https://conda.anaconda.org/conda-forge/linux-64/libglib-2.90.2-hb382ddc_0.conda#49b89a4bfc35cc2bdf2cdc227e1a7e5caf77be7da444b52459511174d0e2dc96
https://conda.anaconda.org/conda-forge/linux-64/libglvnd-1.7.1-ha4b6fd6_0.conda#e31c2436dd5bae4f8f4f0d7ec49915f7da258086f6e021ffca655a34fe03aa8e
https://conda.anaconda.org/conda-forge/linux-64/libglx-1.7.1-ha4b6fd6_0.conda#158da6ed76473cc3e54135f8b1cc3bf4720b793c38f70ea7ae06c5a1477eeb7a
https://conda.anaconda.org/conda-forge/linux-64/libglx-devel-1.7.1-ha4b6fd6_0.conda#421dc650b694fc54d9890bc83d3ef4a38d309a03065241997c325de26d63a6dc
https://conda.anaconda.org/conda-forge/linux-64/libgomp-16.2.0-he0feb66_8.conda#66aa3729152f1bad108959d3000dd2bdb21115cf0a126a74c8b063acc8af5edd
https://conda.anaconda.org/conda-forge/linux-64/libharfbuzz-15.0.0-h23af247_0.conda#d3190aedc31b449627ba5bdb8423a62fd234623ab99959c0a5a580e4d6ef6420
https://conda.anaconda.org/conda-forge/linux-64/libharfbuzz-devel-15.0.0-h23af247_0.conda#1409a10889a683a95eff4eac5bd2f99631f40c3ef51f7fbd139a90cc3bc36862
https://conda.anaconda.org/conda-forge/linux-64/libhwloc-2.15.0-default_hd7c4d0c_1001.conda#a140f8b94caad6ea27e9deba66a74ae2566976591db8a867677c652add6ee5a0
https://conda.anaconda.org/conda-forge/linux-64/libhwy-1.4.0-h57c4cff_2.conda#06ab9eb5db305b29f0f671dced4a43eca4b0c1990351bad963d25341057f74d4
https://conda.anaconda.org/conda-forge/linux-64/libiconv-1.18-h0cb94f2_3.conda#f943117edb9cd4d9c61cc972eee5a34291dc55ea7a6e9e38da104995841cbcb6
https://conda.anaconda.org/conda-forge/linux-64/libjpeg-turbo-3.2.1-h7cc23a3_0.conda#2f7d092a3212884825c43814575225fde8a9190611bc0e38c55e0dae45e329ac
https://conda.anaconda.org/conda-forge/linux-64/libjxl-0.12.0-heb2dce7_4.conda#e7f83c4aeb118ce0f532c9853bc904f73a876cb6de9046f6da46434f47735b9b
https://conda.anaconda.org/conda-forge/linux-64/liblapack-3.11.0-12_h47877c9_openblas.conda#f048e68a22fbdd927b8a7e007c3da19c6f1d2c08a9e4f6065af68f463c369f19
https://conda.anaconda.org/conda-forge/linux-64/liblapacke-3.11.0-12_h6ae95b6_openblas.conda#ffeb8b11666b497e21666a056928aabf77e4262f7f8e54bfc0dceff2e2cd288c
https://conda.anaconda.org/conda-forge/linux-64/liblzma-5.8.5-h7cc23a3_0.conda#1c8eed71afb44eb91bb021853327bf9ae32d42087cb099a2af129000b1cebabb
https://conda.anaconda.org/conda-forge/linux-64/liblzma-devel-5.8.5-h7cc23a3_0.conda#55af951dad2a06c3bc951519bb1606eb5c757841605ea2f0d65a13d21ec90d31
https://conda.anaconda.org/conda-forge/linux-64/libmpdec-4.0.0-hb03c661_2.conda#46820b4a835e175940ae20bec00fdddaff804cda27a1408ab1b95e77a2196437
https://conda.anaconda.org/conda-forge/linux-64/libntlm-1.8-hebe6cf0_3.conda#e2abd4814b562672e7321e15bd0cf3450a18ab35d4e671eea169082125a278ab
https://conda.anaconda.org/conda-forge/linux-64/libogg-1.3.5-hebe6cf0_2.conda#d4c3343cc58f55a7f919e874ef3a3227db5adc77b79d281e22bb37db47d6c6b6
https://conda.anaconda.org/conda-forge/linux-64/libopenblas-0.3.34-pthreads_hf13c14d_2.conda#69a722751e14eab2eb3bfdcb9acb1187afbd962b0c49b48d829341e0f6787f60
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-2026.3.0-hb2f3c86_0.conda#b52a974c4414aaf035ea9925e2f584d4a5b54194a7944978650a36c0153a8d9c
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-auto-batch-plugin-2026.3.0-h9f30d58_0.conda#d70333e5fb2cab7518ba7db2fab371a98670a1b74e7bd53b49e18f1d55e67e38
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-auto-plugin-2026.3.0-h9f30d58_0.conda#c9d1c80ec9b267cbbcbf234a358087ea42903f3bccdbbc7c663782943b4679ca
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-hetero-plugin-2026.3.0-hfeb6f35_0.conda#b0614ed14c8896c3c60d06522a40d5e4414024112fe88e6eab62afcbfb259a03
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-intel-cpu-plugin-2026.3.0-hb2f3c86_0.conda#2306149a9b5fbac3a7f4217c868c504cb1706691ef9f63c4d6b0661cd84e160c
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-intel-gpu-plugin-2026.3.0-hb2f3c86_0.conda#1442f41ff6ae171aba788c6e3bf1b156759b9f239d06a974f723b56e8bcb067b
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-intel-npu-plugin-2026.3.0-hb2f3c86_0.conda#1634885934423c4ffbaee56d9699190adc67334eab92b370f9015e5fc1247e58
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-ir-frontend-2026.3.0-hfeb6f35_0.conda#4bca7d1b71182b1c95a82e77ad01402b261dac603acd9200f5b492e65bc8ca3d
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-onnx-frontend-2026.3.0-h6c33c14_0.conda#f07168ce6d25aa529458c5c548df0b0e8b4033c8093a22aed92ee818c2e06679
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-paddle-frontend-2026.3.0-h6c33c14_0.conda#3f28b4438c3014c5b05d196cf4abbb7214dc5877b887100f7663eff722347713
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-pytorch-frontend-2026.3.0-h0542e35_0.conda#9ae24b2df1aeda9aedfcc6ba08fcf1ba34b169481ff874288310282ce5659d07
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-tensorflow-frontend-2026.3.0-h565fa1b_0.conda#d1a027725dc6d6c2558e9e2b5ea65f99e982ec6adf575cef49be1ab5ecae8a47
https://conda.anaconda.org/conda-forge/linux-64/libopenvino-tensorflow-lite-frontend-2026.3.0-h0542e35_0.conda#0a48ed163e475f3eff7ee358921f1393bbc769a58412c3b84cf27d86d1253440
https://conda.anaconda.org/conda-forge/linux-64/libopus-1.6.1-hebe6cf0_1.conda#82873b6c8478e19ab7aef0828ad3619b6633ad185a90a52f39dcb2c30c0c075e
https://conda.anaconda.org/conda-forge/linux-64/libpango-1.58.2-hce4e988_3.conda#251dfa10f843dfb14ccc8c33d7ec0f18ac75f51be119100f65468a046b1b33ce
https://conda.anaconda.org/conda-forge/linux-64/libpango-devel-1.58.2-h317d9d0_3.conda#75df9cf6e8c8b94648beaa8c7bf0d3c1efd7c3e0ebfb26529e415185a065c2a3
https://conda.anaconda.org/conda-forge/linux-64/libpciaccess-0.19-hb03c661_1.conda#addc80c69d362a9e6c40305c493139a8e9ee504b2f45a6687dbdaa9da3c6183c
https://conda.anaconda.org/conda-forge/linux-64/libplacebo-7.360.1-h9669efe_2.conda#a07c0d8c5804f06975e45146f239bb3be3c212f7cafedff8da165e254ceab4ad
https://conda.anaconda.org/conda-forge/linux-64/libpng-1.6.59-h922cc85_0.conda#c7381be8ef713501f6cd2f5ad473e401f2edeaec3c46788296b8dbf0de165e15
https://conda.anaconda.org/conda-forge/linux-64/libpq-18.7-h3883810_2.conda#cae35055ca89397ba2adecf7da6e8fcaccffaf4d7af81e9091364fdf43ba2163
https://conda.anaconda.org/conda-forge/linux-64/libprotobuf-7.35.1-h622638d_3.conda#37c51fbc936a6bb8bf5f67c8f056edacaaa41e8603738bc8a4dee186292bb114
https://conda.anaconda.org/conda-forge/linux-64/libpython-3.14.10-hd51c5da_101_cp314.conda#edda2598a9b0cfc9eba503b675d9415d48a384b92a0209ed50235c8fb193b730
https://conda.anaconda.org/conda-forge/linux-64/libraqm-0.11.0-h6406941_0.conda#ab3ccb9fd5816f76b18ee8974d359cd2605ca87d8ddef55369dc461b9986f95c
https://conda.anaconda.org/conda-forge/linux-64/librsvg-2.62.4-ha427ee3_0.conda#b8036adad17ceddcef416790131492fd236d34c64a0b2754934903087fa84279
https://conda.anaconda.org/conda-forge/linux-64/libsndfile-1.2.2-hc7d488a_2.conda#57cb5f92110324c04498b96563211a1bca6a74b2918b1e8df578bfed03cc32e4
https://conda.anaconda.org/conda-forge/linux-64/libsqlite-3.54.1-h13e7031_0.conda#07b3c98282022f05781122d073f84e944bfb4299946e8457ece3ce6c384ff78e
https://conda.anaconda.org/conda-forge/linux-64/libstdcxx-16.2.0-h934c35e_8.conda#c5b1574a8f1a09ef5bd949726861969e096cd6196e28bb423776156c4dc2a399
https://conda.anaconda.org/conda-forge/linux-64/libstdcxx-ng-16.2.0-hdf11a46_8.conda#2c525067909369b2ff89e6c84db040ecf2ec7d00c3a970d51621062aae11d03c
https://conda.anaconda.org/conda-forge/linux-64/libsystemd0-262.2-h26e0ef7_2.conda#224e65feded17aeedbb354c089b838151c6c77c5a6dfc539853d92fa9cdff8a1
https://conda.anaconda.org/conda-forge/linux-64/libtiff-4.7.2-h57b6509_4.conda#8f75380893a07377126dd6577e9623036971b5876200a8e7ffb431cbb3966667
https://conda.anaconda.org/conda-forge/linux-64/libudev1-262.2-h26e0ef7_2.conda#51c67099da7e0845b30b172c786f1f0ed8694f2998c3a0e06aaced3d4947aea7
https://conda.anaconda.org/conda-forge/linux-64/libunwind-1.8.3-hd2e8b67_1.conda#298ad2cd734582f2f21b4026fe8d1856b3b2e8d2a673a21a31b965adf3b54750
https://conda.anaconda.org/conda-forge/linux-64/liburing-2.15-h4dbf13b_1.conda#0f7961657a5bb65704d5de163c6a4405b6d5a922f8b94443fceec9682f744be0
https://conda.anaconda.org/conda-forge/linux-64/libusb-1.0.30-h0d1bbbc_1.conda#e4a2807bf3306672f2f91f481e347d8d5d24e786130123cffe36a3d0d282d87e
https://conda.anaconda.org/conda-forge/linux-64/libuuid-2.42.4-hcfc3c73_1.conda#0e2e8f2daa9306e67f046e31092d637431d8cf0a26c407ab22401d108c2d4631
https://conda.anaconda.org/conda-forge/linux-64/libva-2.24.1-hb83e432_1.conda#ce7fbe2855257467196613b9fa2bdedb36d4fc3419c43804e52cfe9eb094a35e
https://conda.anaconda.org/conda-forge/linux-64/libvorbis-1.3.7-hfd37b1b_3.conda#67d5fa5126849634b7201fcd7ea7ebac706929d2653efd3fa294052802fb56d9
https://conda.anaconda.org/conda-forge/linux-64/libvpl-2.16.0-h54a6638_0.conda#38850657dd6835613ef16b34895a54bea98bc7639db6a649c886b331635714fc
https://conda.anaconda.org/conda-forge/linux-64/libvpx-1.15.2-hd2095e1_1.conda#fa57017db022e72a4bf7f0136998340fff87a1f1304b4f6c91d9947ff2fdc9e4
https://conda.anaconda.org/conda-forge/linux-64/libvulkan-loader-1.4.363.0-h0e34353_0.conda#3d15bb590ffb7ee6fdf9cd68333879312c53fbbd0e0780406aee2c0cea4e6fa2
https://conda.anaconda.org/conda-forge/linux-64/libwebp-base-1.6.0-hd42ef1d_1.conda#8415001414f488c85b72b9d8cc2071dfb3981a47bc3c8eb56ef91a57d12eae7f
https://conda.anaconda.org/conda-forge/linux-64/libxcb-1.17.0-hb83e432_3.conda#38021f35547021762c04860d1c9f2d3186b83e090e5f1773216045de06cf10cc
https://conda.anaconda.org/conda-forge/linux-64/libxcrypt-4.4.38-h280c20c_0.conda#f7e9292dd219a6435bbb1223da9586c3e70d66d169c5a92f08db3f2127df04e9
https://conda.anaconda.org/conda-forge/linux-64/libxkbcommon-1.13.3-h59c2f34_0.conda#100f06f59923c2a532787c0bb1b4d5b732eb17673a75f64dd38e35e806636048
https://conda.anaconda.org/conda-forge/linux-64/libxml2-16-2.15.4-hf3af7cc_1.conda#d1906463070c21f3215cd5de93164f31c44d5bac6ae9b5d8f5adf42b1e304039
https://conda.anaconda.org/conda-forge/linux-64/libxml2-2.15.4-h7df9aa5_1.conda#8c32be9e8720bc413d2b4267517459d7d71fad4a5f398a2aa8319b6d7b8a00e6
https://conda.anaconda.org/conda-forge/linux-64/libxslt-1.1.45-h8e12856_1.conda#3beb51b5ce8d2e0690b8517d3d955972d502cfbe2899279cbb9cbb6ff134d360
https://conda.anaconda.org/conda-forge/linux-64/libzlib-1.3.2-hc0fcb76_4.conda#0b0ff174da9faea7d76cbb844cc6bc566a1bb2ab7a03d1d4d2959ea984d247c3
https://conda.anaconda.org/conda-forge/linux-64/llvmlite-0.50.0-py314ha205197_2.conda#a8775862613a0fcbd3a94a2a41b601c5e790d648538d6c0c43ceda33a0fe75b8
https://conda.anaconda.org/conda-forge/linux-64/lz4-c-1.11.1-hee9eb32_0.conda#e66dc54f3f3547f1988dc3ef606f2790d7fde24037ffd0a19b4f58e2895f4183
https://conda.anaconda.org/conda-forge/linux-64/mad-0.15.1b-h9c3ff4c_1.tar.bz2#55a8c3bc156fac8aad1f9ff64a9829fb0f38d2f8db63c0f77a9c5944e8ca1b92
https://conda.anaconda.org/conda-forge/linux-64/markupsafe-3.0.4-py314h93e9acf_5.conda#c816f30e73bb9b4fe7536ec60a4c51887ebff3bb9dc3dadf8b4b84c7b67f6743
https://conda.anaconda.org/conda-forge/linux-64/matplotlib-base-3.11.2-py314h9124352_2.conda#94a3d4b491993e7cb69d303c4274f695918aa862f2ef8f56510c38feda5c83ee
https://conda.anaconda.org/conda-forge/linux-64/mpg123-1.32.9-h8142553_0.conda#72393d525761389d0225534d20f4cd917e255704f337f84939b74464d9bc6acb
https://conda.anaconda.org/conda-forge/linux-64/msgpack-python-1.2.4-py314h5383ef5_1.conda#5b32ee49cadd4b89944e0246d8b705417cabf3a6623ac0258a8b082913b4b05e
https://conda.anaconda.org/conda-forge/linux-64/ncurses-6.6-hdb14827_1.conda#5d46557214ed184381dafe835b7c94a474a1c3b307a08a250b1ea4779b44ffb3
https://conda.anaconda.org/conda-forge/linux-64/ngram-1.3.17-hb700be7_0.conda#24c88aa7f1ade9d4493ade7f31d8e4c5d2d2a818df77a592dfc8f65b4ad45124
https://conda.anaconda.org/conda-forge/linux-64/numba-0.68.1-py314hf3b331d_1.conda#44e58df9b2e437a23a93b05cb1d5314a350cd21152b15ec30f68083ff9810228
https://conda.anaconda.org/conda-forge/linux-64/numpy-2.5.5-py314hd3a7d6b_1.conda#aeedf461b8ca064170c9577d458e755e27ec72ae344cb5e7b3d96d862dac3f77
https://conda.anaconda.org/conda-forge/linux-64/ocl-icd-2.3.4-hb03c661_1.conda#75f3bf733523a338f73d6c276c4a26634877cd970edb558f2769d9fa52b100a9
https://conda.anaconda.org/conda-forge/linux-64/openfst-1.8.4-h7148c6a_2.conda#997961d4e56dc7229796e817560774c0d3fed0ecca5a0344a686b840a1270bc0
https://conda.anaconda.org/conda-forge/linux-64/openh264-2.6.0-h8c49934_2.conda#6d54eeb307488f725a8f14af955467249735fa69ffd822763e53784aff05b8a3
https://conda.anaconda.org/conda-forge/linux-64/openjpeg-2.5.4-heb1ab33_2.conda#131688a88bea8da92fe418c4558c5073435e2848911bc4c836c3a9dd5994b4aa
https://conda.anaconda.org/conda-forge/linux-64/openldap-2.7.2-hbc21106_1.conda#e69ce751a67f3ee1b1629d74e4a16327f73a3882160730fc99ba0cf513d33ab4
https://conda.anaconda.org/conda-forge/linux-64/openssl-3.6.5-h781a0a9_0.conda#9c1533f1cf784f0e250919c0c9762d0b0e6bc727a79290ffb7cea1ceca1d038c
https://conda.anaconda.org/conda-forge/linux-64/pango-1.58.2-h2f58602_3.conda#255c7311441dddee7858279b799156387a6719d3a114dce861cbf379f6fb9d6e
https://conda.anaconda.org/conda-forge/linux-64/pcre2-10.49-h8b3dc9c_0.conda#63784a2dd0231cf8944b31a781b4ebab48954a94cd455d13585874370e46b658
https://conda.anaconda.org/conda-forge/linux-64/pgvector-0.8.6-h1b92c21_0.conda#c822d543da828d00f48fd67973a8661edcc67342ea7bda8aa51d7d05ee6f4395
https://conda.anaconda.org/conda-forge/linux-64/pillow-13.0.0-py314h50bfbbb_1.conda#459bf5044054d6131f43dc7cec5bf6d4cef37f38461baa215f769b8dd05899b1
https://conda.anaconda.org/conda-forge/linux-64/pixman-0.46.4-h54a6638_3.conda#829d8288764282de5a9f7b9169acb75cc7dc0b6c3fe2535cfe87dea3436bbc5d
https://conda.anaconda.org/conda-forge/linux-64/postgresql-18.7-h731ca11_2.conda#2909b713db1ef29187486ab5c86f206f6a9c3a1b96e63719815cee5948f7eb59
https://conda.anaconda.org/conda-forge/linux-64/psycopg2-2.9.13-py314hce6ae18_0.conda#fbc821d22f06ef36eb988f0bd30aa36dcc540fff3c56f98c3a6b9c96744a3e1d
https://conda.anaconda.org/conda-forge/linux-64/pthread-stubs-0.4-h7cc23a3_1004.conda#4a44fd00ea73b79ca2c89b0727b9ccf61c506ead71e67a9abfa4c590042b5a4a
https://conda.anaconda.org/conda-forge/linux-64/pugixml-1.15-h3f63f65_0.conda#23c98a5000356e173568dc5c5770b53393879f946f3ace716bbdefac2a8b23d2
https://conda.anaconda.org/conda-forge/linux-64/pulseaudio-client-17.0-hb10c1b2_5.conda#d31557b2c7b877ad9a93e900d2d38bc2b893453044d984e8cb1842be5fafa015
https://conda.anaconda.org/conda-forge/linux-64/pynini-2.1.7-py314h9891dd4_2.conda#081b52387f6aea1fb8bb339a63458dfc4c45bac53715ede363827af580546c18
https://conda.anaconda.org/conda-forge/linux-64/python-3.14.10-heae1dce_101_cp314.conda#23bd4c9b8ccef66bd147ed4a8dcfb8e837049d27c3e78469f1de70a196c946f4
https://conda.anaconda.org/conda-forge/linux-64/pyyaml-6.0.3-py314h93e9acf_4.conda#566189ab3e3708aa1d9bb8faff07d56e68da5ebd14a223c3ce06c9accc6fdea3
https://conda.anaconda.org/conda-forge/linux-64/qhull-2020.2-haf43d43_6.conda#73f730b1d917a365ebd7725c991d528163447d0fe191eaaca74d4864d44cd021
https://conda.anaconda.org/conda-forge/linux-64/readline-8.3-h45f7bd0_2.conda#ccbf9d768e84148486f7145aafb4c2ded28c8ce507530b48df17a52a9167a9fb
https://conda.anaconda.org/conda-forge/linux-64/scikit-learn-1.10.0-np2py314h9e1d7c2_0.conda#6e919be8346f6d4fc365d2bf76c4eb8fb2b6facda8b08227113c646f7cfb4c8f
https://conda.anaconda.org/conda-forge/linux-64/scipy-1.18.1-py314hd3a7d6b_5.conda#ef19ab6bd45c20f0324d8999a7bbb8e3f0a0a0999a2abd71757be9f0dd12c549
https://conda.anaconda.org/conda-forge/linux-64/sdl2-2.32.56-hee9eb32_1.conda#2d4486899f0f099a4ed061d1502895fe65006812e64b896a95a425bad7d83088
https://conda.anaconda.org/conda-forge/linux-64/sdl3-3.4.22-h8e1bbd5_0.conda#5470e866348ed792dd2e1e4b7f3c3c938005c67fbf423a6af54c34c53c5b62f7
https://conda.anaconda.org/conda-forge/linux-64/shaderc-2026.4-hcebf71c_1.conda#5cbe27520e948983863fd2f2ce59b2585d261430875c42c51a2dec823806694b
https://conda.anaconda.org/conda-forge/linux-64/snappy-1.2.2-h34e00bb_2.conda#8635d10c7f127808b09c0c8e77b21a255829e0934e49326548c949f7e0551f09
https://conda.anaconda.org/conda-forge/linux-64/sox-14.4.2-h8c9d6be_1021.conda#689c4c03b7b77febf9a3f15284a814ac39263ebb93de81cd49ce071d49628fa2
https://conda.anaconda.org/conda-forge/linux-64/soxr-0.1.3-h7cc23a3_4.conda#6f98738f7cd73558ca659bbd996587da26593975f56bc70195904a546c1e91b1
https://conda.anaconda.org/conda-forge/linux-64/soxr-python-1.1.0-py312ha6a3dbb_1.conda#6fbb46f27a5f4012038cefff1d27c046f7531f3456a312b997e583ffa3b13b5b
https://conda.anaconda.org/conda-forge/linux-64/spirv-tools-2026.4-h7148c6a_2.conda#e8791349946b2c98ffa5cc67cf1525931e066aef8a01800d6f7c151444a3f052
https://conda.anaconda.org/conda-forge/linux-64/sqlalchemy-2.1.10-py314hfe1a184_0.conda#f8ab124f55ed5c8c6bc73248679142a0daede979b13d5573827d270f0000723f
https://conda.anaconda.org/conda-forge/linux-64/sqlite-3.54.1-h9ffa6c4_0.conda#75d479f5eef99880e81f4502376ace68b6920c02b28212e318f1b5c017c71f1a
https://conda.anaconda.org/conda-forge/linux-64/svt-av1-4.2.0-hd2095e1_1.conda#09c242d480632acca31f2a510c9a9f65bb8cca1e82b73d2d0261ec837fff48be
https://conda.anaconda.org/conda-forge/linux-64/tbb-2023.2.0-haa8c3ee_0.conda#5f95cb083354fbd84da9a6e80413bd00a36981487c70a0adefd64bc583f327ce
https://conda.anaconda.org/conda-forge/linux-64/tcm-1.6.0-haa8c3ee_0.conda#3ee5f1a172a0d4d97674de8ea07e75c1916d9ed7514bbc24142c9b88adc396fe
https://conda.anaconda.org/conda-forge/linux-64/tk-8.6.13-noxft_h1df4ec4_4.conda#a1a241d172c1ccab067ba245206dd048bc3c2d1b84504b53c9468e99adfc16a1
https://conda.anaconda.org/conda-forge/linux-64/tzcode-2026f-hebe6cf0_1.conda#d781f43089eedbc35f08763512ab1e1547b87f5f538b2c3dcd34e6c25dea8c12
https://conda.anaconda.org/conda-forge/linux-64/wayland-1.26.0-hc1c935e_2.conda#df65b987979e6d7f88e756494da5a230d4f2d08d17437d04eecd35559c3a04e4
https://conda.anaconda.org/conda-forge/linux-64/x264-1!164.3095-pl5321h63c0a64_3.conda#4a9f0f54bc10d3bf2e0bde433672942be0bc7f561457b7902a44fbb8d51d3efb
https://conda.anaconda.org/conda-forge/linux-64/x265-3.5-h73f68a7_4.conda#fbf129786d8ed8949bddad9959c5edae25dc968efbe43a6567625f66d4bcf3b2
https://conda.anaconda.org/conda-forge/linux-64/xkeyboard-config-2.48-hebe6cf0_1.conda#5d803109509756b39e018b780746ed4210cff640eb428fd58fa6c64c9c15ae6b
https://conda.anaconda.org/conda-forge/linux-64/xorg-libice-1.1.2-h280c20c_0.conda#49b532d1df875c6749d9078b56a76f3f5db49a5abe0ca620b593ed474ef0ebf1
https://conda.anaconda.org/conda-forge/linux-64/xorg-libsm-1.2.6-h0d788c3_1.conda#ef907caee0665cf3b0f775602cc50e388e3bade8ce22ecade0873ff26604b2fd
https://conda.anaconda.org/conda-forge/linux-64/xorg-libx11-1.8.14-hb83e432_0.conda#1815dc9900bf3a4678caeb343bccbbc74cd5e5a5ff3f6e0a2c01c5e19cd9d30b
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxau-1.0.12-h7cc23a3_2.conda#3ec065b94554dc48a4ca582a960a5484bc166b26e83ce0954653e08d17e8bd53
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxcomposite-0.4.7-h7cc23a3_1.conda#7682b46d2cd9a8529c477e717336cccec82e4d044fb83b0dded3d150b07fe55c
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxcursor-1.2.3-h7cc23a3_1.conda#5a819cd8d06656559349175be63bab398947e9755fe54692fab1bfab5385211a
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxdamage-1.1.6-h7cc23a3_1.conda#955a73a3ce9e0b13d354c0e4d0786123466fb37b99e9f5793482413fb4fefa5a
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxdmcp-1.1.5-h7cc23a3_2.conda#8a095df9bc1d2e50f2504ce8858a047ae29ea634aad6cc0b43298c63361da6d9
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxext-1.3.7-h7cc23a3_1.conda#aa9bbe8b278aacc194e280ff5037f9f9a1f2c5b33ed97de8e7f01cfbe90dda43
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxfixes-6.0.2-h7cc23a3_1.conda#aec84f554fc897bf4085c7bc8b8f0740e4c224e13bca3cc51c93e7699d56f83a
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxi-1.8.4-h7cc23a3_0.conda#bb12543188be23b6e16e478d8b550d4e60bb52dc9c6f0667a5c865ceb3e7a881
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxinerama-1.1.6-hd2095e1_1.conda#4bd09fade2b2ca9f69cd6c5211f7fb172b81a43697aa1f009cab48eec5a233bf
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxrandr-1.5.5-h7cc23a3_1.conda#05a7f25d7f7f5cd32b27a019233ece97167fd8ade255bc13a0e49e53387f4c30
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxrender-0.9.13-h7cc23a3_0.conda#008d610d6ec1d021ad678024afd5dcf534ff84d9c1e9d2877ff36d112c89896f
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxscrnsaver-1.2.4-h7cc23a3_1.conda#14fd1bc5ec4b5af5ff0a897f1aed28a4358e44ad63bbd996b08d7508629a15fc
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxtst-1.2.6-h7cc23a3_0.conda#9d8e7a2db860da3f362284650b447a96688b834bdb3122707b04bae512a1a178
https://conda.anaconda.org/conda-forge/linux-64/xorg-libxxf86vm-1.1.7-h7cc23a3_1.conda#264ddaeba8de4fe17fb25d10c6f6c2aac5d8d41d8883a0976dae59b528ef9520
https://conda.anaconda.org/conda-forge/linux-64/xorg-xorgproto-2025.1-hebe6cf0_3.conda#8e9c7ca4fcfe9f0c300e4aa853b79c25411fc4e470decfe8f909b74f60dfb6dd
https://conda.anaconda.org/conda-forge/linux-64/yaml-0.2.7-hebe6cf0_0.conda#ddd9a2d5f0f792d3c030125a37ba5ce6e118277136b26f0f3a544956a069637a
https://conda.anaconda.org/conda-forge/linux-64/zlib-1.3.2-hc0fcb76_4.conda#82cc3327a428ecee3b615b9df2e9ec3574738f2972e7ce27e1852a948bd7adae
https://conda.anaconda.org/conda-forge/linux-64/zlib-ng-2.3.3-hce19668_1.conda#8b786bb4380fa69a718b08a400040b865bc9207eda337e0a1955717c3c3a9403
https://conda.anaconda.org/conda-forge/linux-64/zstd-1.6.0-h5c3369b_0.conda#9be09472e95d66a2785b4cea74e7705b3da1e31202d5fcf6127aaa4d8557eb61
https://conda.anaconda.org/conda-forge/noarch/_python_abi3_support-1.0-hd8ed1ab_3.conda#2a7204314663eeda5dec482a956f0e2eaf289bd5b9953eaaaad0e81aa64638f2
https://conda.anaconda.org/conda-forge/noarch/adwaita-icon-theme-51.0-unix_0.conda#def01b148aa54d4de29b7d4bf58d941c8699582201db14cf78c6c89fa1666434
https://conda.anaconda.org/conda-forge/noarch/anyio-4.16.0-pyh5ded981_1.conda#7a5d6533f3b9a59a19a7492865ff4492c1c170396c0c04b2f9c5820f603610d9
https://conda.anaconda.org/conda-forge/noarch/ca-certificates-2026.11.20-hbd8a1cb_0.conda#8c104262bf331b14478e36c6cedd63b558d4b7ff96f218742a91878353edeed1
https://conda.anaconda.org/conda-forge/noarch/certifi-2026.11.20-pyhd8ed1ab_0.conda#60d65913b729133a61c3dd0497155703d7549ee0032e845757629f7c364d28fd
https://conda.anaconda.org/conda-forge/noarch/click-8.5.1-pyh5ded981_0.conda#f26981878e8ccdc82fc9025d25997aff119080486e5d089948cb718d428d8cb0
https://conda.anaconda.org/conda-forge/noarch/cloudpickle-3.1.3-pyh5ded981_0.conda#fc24ea87a1b11d52403201eab7b90be48d57196fd373adc9c4bbce6e3fe689b5
https://conda.anaconda.org/conda-forge/noarch/cpython-3.14.11-py314hd8ed1ab_100.conda#b3249b1f3f0afc34849d8efc35f79835fed9a5ff58ca8634b9eec76625f881d0
https://conda.anaconda.org/conda-forge/noarch/cycler-0.12.1-pyhcf101f3_2.conda#bb47aec5338695ff8efbddbc669064a3b10fe34ad881fb8ad5d64fbfa6910ed1
https://conda.anaconda.org/conda-forge/noarch/decorator-5.3.2-pyhd8ed1ab_0.conda#d8d1bd971c125888113839153f95fd93ce9c3771e97f41d254aa498d8d23505e
https://conda.anaconda.org/conda-forge/noarch/filelock-4.5.3-pyh5ded981_0.conda#d741f72711a875e9e0c2fce4fd1f98e0e21f51faba457b2cd6b143fad8fed609
https://conda.anaconda.org/conda-forge/noarch/font-ttf-dejavu-sans-mono-2.37-hab24e00_0.tar.bz2#58d7f40d2940dd0a8aa28651239adbf5613254df0f75789919c4e6762054403b
https://conda.anaconda.org/conda-forge/noarch/font-ttf-inconsolata-3.000-h77eed37_0.tar.bz2#c52a29fdac682c20d252facc50f01e7c2e7ceac52aa9817aaf0bb83f7559ec5c
https://conda.anaconda.org/conda-forge/noarch/font-ttf-source-code-pro-2.038-h77eed37_0.tar.bz2#00925c8c055a2275614b4d983e1df637245e19058d79fc7dd1a93b8d9fb4b139
https://conda.anaconda.org/conda-forge/noarch/font-ttf-ubuntu-0.83-h77eed37_4.conda#a7384ac883b1acf492fd1aef27431f0f1a647bbb8b5709a1bfab11b0a765f5e5
https://conda.anaconda.org/conda-forge/noarch/fonts-conda-ecosystem-1-0.tar.bz2#a997f2f1921bb9c9d76e6fa2f6b408b7fa549edd349a77639c9fe7a23ea93e61
https://conda.anaconda.org/conda-forge/noarch/fonts-conda-forge-1-hc364b38_1.conda#54eea8469786bc2291cc40bca5f46438d3e062a399e8f53f013b6a9f50e98333
https://conda.anaconda.org/conda-forge/noarch/fsspec-2026.9.0-pyhd8ed1ab_0.conda#7d17272012e7479ba58f8a72b522d3e88e6837a04a111a278ff417aa82364255
https://conda.anaconda.org/conda-forge/noarch/h11-0.16.0-pyhcf101f3_1.conda#96cac6573fd35ae151f4d6979bab6fbc90cb6b1fb99054ba19eb075da9822fcb
https://conda.anaconda.org/conda-forge/noarch/httpcore2-2.18.1-pyh5ded981_0.conda#3772c7ff2625f276656d314cf05a57cbd9c2e4e05c6943ade886b0ac1c09fe18
https://conda.anaconda.org/conda-forge/noarch/httpx2-2.18.1-pyhdcde35f_0.conda#a494a52a8e11c858eac8d927553ea4336221abf6ac79857b21169dc2313b637e
https://conda.anaconda.org/conda-forge/noarch/huggingface_hub-2.7.0-pyh5ded981_0.conda#6e3d925201c539db069efd1a39282254a4579dd01740a876e2f4e3d76dbf48e3
https://conda.anaconda.org/conda-forge/noarch/idna-3.22-pyh5ded981_0.conda#5c3461e06b967cc5c10d44fd8808923e5e69bf8ba4e4c81d8a89035a60a0db05
https://conda.anaconda.org/conda-forge/noarch/jinja2-3.1.6-pyhcf101f3_1.conda#fc9ca7348a4f25fed2079f2153ecdcf5f9cf2a0bc36c4172420ca09e1849df7b
https://conda.anaconda.org/conda-forge/noarch/joblib-1.6.0-pyhcf101f3_0.conda#96b76ace583404ce4fbc234baa6cdb3de485887913104d4ac51994f9b6656696
https://conda.anaconda.org/conda-forge/noarch/kneed-0.9.0-pyhd8ed1ab_0.conda#e2298cfe604556179e343b0af84dd2eb9c7dce0ceebd790319a2710d2f3e2a87
https://conda.anaconda.org/conda-forge/noarch/lazy-loader-0.6-pyhd8ed1ab_0.conda#861ab479f9997e44ebbf1a9c2f965e48f42990a044df3cb8636f948808de25ab
https://conda.anaconda.org/conda-forge/noarch/lazy_loader-0.6-pyhd8ed1ab_0.conda#2ff423f0cbed44b5b02f581409fca7e21e0ad321ddf07c0784e141b6558a895e
https://conda.anaconda.org/conda-forge/noarch/librosa-1.0.1-pyhd8ed1ab_0.conda#3aacfb03b29c1a1fe57e1636f9c12063d35a4a7544923abdb34bbb4f5f3c70c8
https://conda.anaconda.org/conda-forge/noarch/markdown-it-py-4.3.0-pyhd8ed1ab_0.conda#4ccea503ad204bba76b8911fce9245488456bf31249fc6e3d95c072602dc1143
https://conda.anaconda.org/conda-forge/noarch/mdurl-0.1.2-pyhd8ed1ab_1.conda#78c1bbe1723449c52b7a9df1af2ee5f005209f67e40b6e1d3c7619127c43b1c7
https://conda.anaconda.org/conda-forge/noarch/montreal-forced-aligner-3.4.5-pyhd8ed1ab_0.conda#af5bd62a44f44f5079481c5ee2d51067785ec299cdc65cf7ec56608628c43312
https://conda.anaconda.org/conda-forge/noarch/munkres-1.1.4-pyhd8ed1ab_1.conda#d09c47c2cf456de5c09fa66d2c3c5035aa1fa228a1983a433c47b876aa16ce90
https://conda.anaconda.org/conda-forge/noarch/narwhals-2.31.0-pyh5ded981_0.conda#d15edd11fa800f67e9261c737f21ae231ff55fc1f0c12df2950a8fc56b45ffc5
https://conda.anaconda.org/conda-forge/noarch/opencl-headers-2025.06.13-hcee39b2_1.conda#a07d9a370e30456ab09d2087cbb6d0b73fd5a8c3f01cca3db601d28577a7221b
https://conda.anaconda.org/conda-forge/noarch/packaging-26.4-pyhc364b38_0.conda#168392f26ecbcf0156efa425ac730d19466ccffad55b15cb90b7f19683b18a31
https://conda.anaconda.org/conda-forge/noarch/pgvector-python-0.5.1-pyh5ded981_0.conda#8e8dc418bb14fee4a489e3ef8c122fe05367a7a6177e9927d46203512d90a9e2
https://conda.anaconda.org/conda-forge/noarch/pip-26.3.1-pyh145f28c_0.conda#6af74714374c2e31cbcf04343fd131e8dcef517a3c0a68fb3592020633234b8b
https://conda.anaconda.org/conda-forge/noarch/platformdirs-4.14.10-pyh5ded981_0.conda#916d3612f71cef3b40ae0892c8c7c56188e404905e94cc61a36bd20cb43d6946
https://conda.anaconda.org/conda-forge/noarch/pooch-1.9.0-pyhd8ed1ab_0.conda#081e52c4612830bf1fd4a9c78eebaf335d1385d74ddfd328b1b2f26b983848eb
https://conda.anaconda.org/conda-forge/noarch/praatio-6.2.2-pyhd8ed1ab_0.conda#4290f6459504697ca5da629349ea2f91499df7c6f17691f3d522b2ce03ec5896
https://conda.anaconda.org/conda-forge/noarch/pycparser-3.12-pyh5ded981_1.conda#eefb1b2140c1a6c33a85186f954e857e1a824365deeda4e11db9b99c1b5950aa
https://conda.anaconda.org/conda-forge/noarch/pygments-2.21.0-pyhcf101f3_0.conda#f5f015ff1bc3e1b7fc08eee096b1865234189ae0b82bebdb86a5369116e42fa0
https://conda.anaconda.org/conda-forge/noarch/pyparsing-3.3.3-pyh5ded981_0.conda#dc10d64d4b9a1310083b2f563416ab45560ee2a04fd6baab40f223f2b1ab37bc
https://conda.anaconda.org/conda-forge/noarch/pysoundfile-0.14.0-pyhcf101f3_0.conda#420c7af7e30a818851fbe94e25d063285de44a17c671b4e88deac71fa19fe0e8
https://conda.anaconda.org/conda-forge/noarch/python-dateutil-4.0.0-pyh5ded981_0.conda#8038f7048c97299f7fe7c8ce957da65b8ada9839afd0f66e345d3096082da975
https://conda.anaconda.org/conda-forge/noarch/python-gil-3.14.11-h4df99d1_100.conda#1caec0285a19e5316e349c28f5fcdcde04221ecab8f08ec7dbcb5af0a16446cb
https://conda.anaconda.org/conda-forge/noarch/python-tzdata-2026.6-pyh5ded981_0.conda#bb29725d0d84f5e98f221f2f0afbad4a44cd67b016ab48388592c940bbd75a5e
https://conda.anaconda.org/conda-forge/noarch/python_abi-3.14-9_cp314.conda#e7f8e965bbfb98e08feb2365cacdad8bb218fa5b5a0a2752f747287f425f213c
https://conda.anaconda.org/conda-forge/noarch/requests-2.34.2-pyhcf101f3_0.conda#1715246b19c9f85ee022933b4845f2fc14ac9184981b7b7d9b728bec8e9588da
https://conda.anaconda.org/conda-forge/noarch/rich-15.0.0-pyhcf101f3_0.conda#3d6ba2c0fcdac3196ba2f0615b4104e532525ffa1335b50a2878be5ff488814a
https://conda.anaconda.org/conda-forge/noarch/rich-click-1.9.9-pyhfa0c392_0.conda#99e8f00d9142e38ea42dd3609ed912bb391a8c6011532da65a2dfa48e27e24b2
https://conda.anaconda.org/conda-forge/noarch/threadpoolctl-3.8.0-pyhc455866_0.conda#6dde58ec2e194419a7381622a3177fa9d4c424823e9c65b04b905892ce7d7779
https://conda.anaconda.org/conda-forge/noarch/tqdm-4.70.1-pyhfa0c392_0.conda#7c40c84de3de3624c2a753496122dbb880903c796d183e9d4be6c15c310c4bab
https://conda.anaconda.org/conda-forge/noarch/truststore-0.10.5-pyh5ded981_0.conda#4c7ef6ecf5304b1b2f6ead87b6b4baf4b47df3183915c60fe4d186fbe76388bc
https://conda.anaconda.org/conda-forge/noarch/typing-extensions-4.16.0-h69aa097_0.conda#b141933ece3518f6d7b75dfb59451e2f26b405a44c18e2518a83e9a02e09315c
https://conda.anaconda.org/conda-forge/noarch/typing_extensions-4.16.0-pyhcf101f3_0.conda#2d888f90af0686044882c74193ec80a90ec1943145d94a7b1b048958acda1848
https://conda.anaconda.org/conda-forge/noarch/tzdata-2026e-h5d301ff_0.conda#2b7ca858879f183ce2dcc65b300f48a0133d5430550f35b23d80d405a0788dbf
https://conda.anaconda.org/conda-forge/noarch/urllib3-2.8.0-pyh5ded981_1.conda#f892d267de12e031d887b90ea44718358f3558c052dfbac45b10b6cd4cee6705
https://conda.anaconda.org/conda-forge/noarch/wayland-protocols-1.50-hd8ed1ab_0.conda#9061869103bf527526ccecfb217f0b9b553104fd6aee0fb91cafcd6ef6a5ff8f
LOCK
if [[ ! -e "$MAMBA_ROOT_PREFIX/envs/superko-v4" ]]; then
 "$mm" create -y -n superko-v4 -f "$stage/linux-64.lock"
fi
"$mm" run -n superko-v4 python -c 'import kalpy,numpy,soundfile,praatio; from importlib.metadata import version; assert version("montreal-forced-aligner").startswith("3.4.")' || die "Check existing superko-v4 environment. No automatic replacement."
model(){
 dest="$MFA_ROOT_DIR/pretrained_models/$1"
 mkdir -p "$dest"
 file="$2.$3"
 if [[ ! -e "$dest/$file" ]]; then
  fetch "https://github.com/MontrealCorpusTools/mfa-models/releases/download/$1-$2-v$4/$file" "$5"
  install -m600 "$stage/download" "$dest/$file"
 fi
 echo "$5  $file" | (cd "$dest" && sha256sum -c -) || die "Existing model differs. File kept."
}
model dictionary czech_mfa dict 3.3.0 78cb379390fcb5f0c4273d8502c20784b5a901d6d8280b6d9bd335449c618102
model dictionary english_mfa dict 3.1.0 975bf9c7791535c5aec57995e0bd2b77eb7ca364d1d974c2134e07bb0f16b079
model acoustic czech_mfa zip 3.3.0 5bada2971b83f8d1713c52aee221f0e90a2f13ed35357c4a93a10ae51bfdc6fa
model acoustic english_mfa zip 3.1.0 2c08bd4f82c3943dd57ac09aeac99dbce17a1e1bfe9fd932c8d95cd13d971068
rm -f "$stage/download"
cat > "$stage/app.py" <<'SUPERKO_FILE_END'
import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
from pathlib import Path
import subprocess, threading, tempfile, json, time, shutil

BASE = Path.home() / "Superko-Audio-Cleaner"
BASE.mkdir(exist_ok=True)
CFG = BASE / "settings_v5.json"
HERE = Path(__file__).resolve().parent
PROFILES = {
    "Gentle": (120, 250, 20, 25),
    "Standard": (80, 250, 40, 25),
    "Aggressive": (50, 250, 60, 25),
}


class App(Gtk.Window):
    def __init__(self):
        super().__init__(title="Superko Audio Cleaner · 5.5.0")
        self.set_default_size(900, 680)
        self.set_border_width(20)
        self.set_icon_from_file(str(HERE / "icon.svg"))
        self.set_wmclass(
            "superko-audio-cleaner-v5", "superko-audio-cleaner-v5"
        )
        self.src = None
        self.result = None
        self.busy = False
        self.player = None
        self.position = 0
        self.duration = 0
        self.playpath = None
        self.jobs = []
        self.batchdir = None
        self.tmp = tempfile.TemporaryDirectory(prefix="superko-v5-")
        try:
            self.cfg = json.loads(CFG.read_text())
        except Exception:
            self.cfg = {}
        self.lastdir = self.cfg.get("lastdir", str(Path.home() / "Downloads"))
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=7)
        self.add(box)
        title = Gtk.Label()
        title.set_markup(
            '<span size="xx-large" weight="bold">Superko Audio Cleaner</span>'
        )
        title.set_xalign(0)
        box.pack_start(title, False, False, 0)
        row = self.row(box)
        self.label(row, "Local voice cleanup · Superko / Juperko")
        self.button(row, "About & Credits", self.about)
        row = self.row(box)
        self.file = Gtk.Entry()
        self.file.set_editable(False)
        self.file.set_placeholder_text("Choose or drop an audio file")
        row.pack_start(self.file, True, True, 0)
        self.button(row, "Choose audio", self.choose)
        row = self.row(box)
        self.label(row, "Language")
        self.lang = Gtk.ComboBoxText()
        [self.lang.append_text(x) for x in ("Czech", "English")]
        self.lang.set_active(1 if self.cfg.get("lang") == "English" else 0)
        row.pack_start(self.lang, False, False, 0)
        self.label(row, "Profile")
        self.profile = Gtk.ComboBoxText()
        [self.profile.append_text(x) for x in (*PROFILES, "Custom")]
        self.profile.set_active(1)
        row.pack_start(self.profile, False, False, 0)
        row = self.row(box)
        self.label(row, "Original transcript")
        self.button(row, "Load text file", self.loadtext)
        sc = Gtk.ScrolledWindow()
        sc.set_shadow_type(Gtk.ShadowType.IN)
        self.text = Gtk.TextView()
        self.text.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        self.text.set_left_margin(12)
        self.text.set_right_margin(12)
        self.text.set_top_margin(10)
        sc.add(self.text)
        box.pack_start(sc, True, True, 0)
        grid = Gtk.Grid(column_spacing=12, row_spacing=6)
        box.pack_start(grid, False, False, 0)
        self.params = []
        for i, (name, v, lo, hi) in enumerate(
            zip(
                (
                    "Word protection (ms)",
                    "Minimum pause (ms)",
                    "Reduction (dB)",
                    "Fade (ms)",
                ),
                self.cfg.get("params", PROFILES["Standard"]),
                (0, 50, 0, 0),
                (500, 5000, 100, 500),
            )
        ):
            l = Gtk.Label(label=name)
            l.set_xalign(0)
            grid.attach(l, i, 0, 1, 1)
            spin = Gtk.SpinButton.new_with_range(lo, hi, 1)
            spin.set_value(v)
            spin.set_hexpand(True)
            grid.attach(spin, i, 1, 1, 1)
            self.params.append(spin)
        self.profile.set_active(
            next(
                (
                    i
                    for i, v in enumerate(PROFILES.values())
                    if list(v) == [x.get_value() for x in self.params]
                ),
                3,
            )
        )
        self.profile.connect("changed", self.preset)
        for x in self.params:
            x.connect("value-changed", self.custom)
        row = self.row(box)
        self.keep = Gtk.CheckButton.new_with_label("Keep original pauses")
        self.keep.set_active(self.cfg.get("keep", True))
        row.pack_start(self.keep, False, False, 0)
        self.label(row, "Paragraph pause duration")
        self.seconds = Gtk.SpinButton.new_with_range(1, 10, 0.1)
        self.seconds.set_digits(1)
        self.seconds.set_value(self.cfg.get("seconds", 3))
        row.pack_start(self.seconds, False, False, 0)
        self.label(row, "s")
        self.seconds.set_sensitive(not self.keep.get_active())
        self.keep.connect(
            "toggled", lambda w: self.seconds.set_sensitive(not w.get_active())
        )
        self.text.set_tooltip_text(
            "Separate paragraphs with blank lines. Without blank lines each line is a paragraph."
        )
        self.inside=Gtk.CheckButton.new_with_label("In-sentence breath reduction")
        self.inside.set_active(self.cfg.get("inside",True))
        self.inside.set_tooltip_text("Short gaps use a separate margin (25 ms at Standard, increasing above 80 ms Word protection). Maximum reduction 22 dB. Turn off to use the 5.3 algorithm.")
        row=self.row(box)
        row.pack_start(self.inside,False,False,0)
        self.label(row,"Short gaps · 25 ms minimum protection · up to 22 dB")
        self.summary = []
        self.reports = self.button(row, "Logs", self.logs)
        row = self.row(box)
        self.run = self.button(row, "Process audio", self.start)
        self.run.get_style_context().add_class("suggested-action")
        self.button(row, "Play original", lambda *_: self.play(self.src))
        self.button(row, "Play cleaned", lambda *_: self.play(self.result))
        self.button(row, "Stop", lambda *_: self.stop())
        self.seek = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 1, 0.1)
        self.seek.set_draw_value(False)
        self.seek.connect("button-release-event", self.seek_to)
        box.pack_start(self.seek, False, False, 0)
        self.clock = self.label(box, "0:00 / 0:00")
        row = self.row(box)
        self.button(row, "Export WAV", lambda *_: self.export("wav"))
        self.button(row, "Export MP3", lambda *_: self.export("mp3"))
        self.button(row, "Batch processing", self.batch)
        self.status = self.label(box, "Ready")
        self.status.set_line_wrap(True)
        self.bar = Gtk.ProgressBar()
        box.pack_start(self.bar, False, False, 0)
        self.drag_dest_set(
            Gtk.DestDefaults.ALL,
            [Gtk.TargetEntry.new("text/uri-list", 0, 0)],
            Gdk.DragAction.COPY,
        )
        self.connect("drag-data-received", self.drop)
        self.connect("delete-event", self.close)
        GLib.timeout_add(150, self.tick)

    def about(self, *_):
        d = Gtk.Dialog(title="About & Credits", transient_for=self, modal=True)
        d.add_button("Close", Gtk.ResponseType.CLOSE)
        b = d.get_content_area()
        b.set_spacing(10)
        b.set_border_width(16)
        self.label(b, "Superko Audio Cleaner · 5.5.0")
        self.label(b, "Powered by Montreal Forced Aligner and open-source libraries.")
        for name, url in [
            ("Superko Website (Czech)", "https://www.superko.com"),
            ("Juperko Website (English)", "https://www.juperko.com"),
            ("Superko YouTube (Czech)", "https://www.youtube.com/@Superko-com"),
            ("Juperko YouTube (English)", "https://www.youtube.com/@juperko"),
            ("Source code", "https://github.com/superko-com/superko-audio-cleaner"),
        ]:
            b.pack_start(Gtk.LinkButton.new_with_label(url, name), False, False, 0)
        d.show_all()
        d.run()
        d.destroy()

    def row(self, b):
        r = Gtk.Box(spacing=8)
        b.pack_start(r, False, False, 0)
        return r

    def label(self, b, t):
        l = Gtk.Label(label=t)
        l.set_xalign(0)
        b.pack_start(l, False, False, 0)
        return l

    def button(self, r, t, fn):
        b = Gtk.Button(label=t)
        b.connect("clicked", fn)
        r.pack_start(b, False, False, 0)
        return b

    def msg(self, t):
        d = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.INFO,
            buttons=Gtk.ButtonsType.OK,
            text=str(t),
        )
        d.run()
        d.destroy()

    def dialog(self, title, action, patterns=(), name=None):
        d = Gtk.FileChooserDialog(title=title, parent=self, action=action)
        d.add_buttons(
            "Cancel",
            Gtk.ResponseType.CANCEL,
            "Select" if action != Gtk.FileChooserAction.SAVE else "Save",
            Gtk.ResponseType.OK,
        )
        d.set_show_hidden(False)
        d.set_current_folder(self.lastdir)
        if name:
            d.set_current_name(name)
        if patterns:
            f = Gtk.FileFilter()
            f.set_name("Supported files")
            [f.add_pattern(p) for p in patterns]
            d.add_filter(f)
        p = d.get_filename() if d.run() == Gtk.ResponseType.OK else None
        d.destroy()
        if p:
            self.lastdir = str(
                Path(p)
                if action == Gtk.FileChooserAction.SELECT_FOLDER
                else Path(p).parent
            )
        return p

    def choose(self, *_):
        if not self.busy:
            p = self.dialog(
                "Choose audio",
                Gtk.FileChooserAction.OPEN,
                ("*.mp3", "*.wav", "*.MP3", "*.WAV"),
            )
            if p:
                self.set_source(p)

    def set_source(self, p):
        if self.busy:
            return
        self.stop()
        self.src = Path(p)
        self.playpath = self.src
        self.result = None
        self.file.set_text(str(p))
        self.position = 0
        self.duration = self.probe(p)
        self.seek.set_range(0, max(1, self.duration))
        self.seek.set_value(0)

    def drop(self, w, c, x, y, data, info, t):
        from urllib.parse import urlparse, unquote

        uris = data.get_uris()
        p = unquote(urlparse(uris[0]).path) if uris else ""
        ok = (
            not self.busy
            and Path(p).is_file()
            and Path(p).suffix.lower() in (".wav", ".mp3")
        )
        if ok:
            self.set_source(p)
        c.finish(ok, False, t)

    def loadtext(self, *_):
        p = self.dialog(
            "Load transcript", Gtk.FileChooserAction.OPEN, ("*.txt", "*.lab")
        )
        if p:
            try:
                self.text.get_buffer().set_text(Path(p).read_text(encoding="utf-8-sig"))
            except Exception as e:
                self.msg(e)

    def logs(self, *_):
        d = BASE / "logs"
        d.mkdir(exist_ok=True)
        subprocess.Popen(["xdg-open", str(d)])

    def save(self):
        self.seconds.update()
        data = dict(
            lang=self.lang.get_active_text(),
            params=[s.get_value() for s in self.params],
            lastdir=self.lastdir,
            keep=self.keep.get_active(), inside=self.inside.get_active(),
            seconds=round(self.seconds.get_value(), 1),
        )
        with tempfile.NamedTemporaryFile(dir=BASE, mode="w", delete=False) as fp:
            json.dump(data, fp)
        Path(fp.name).replace(CFG)

    def custom(self, *_):
        if not getattr(self, "setting", False):
            self.profile.set_active(3)

    def preset(self, *_):
        self.setting = True
        for spin, v in zip(
            self.params, PROFILES.get(self.profile.get_active_text(), ())
        ):
            spin.set_value(v)
        self.setting = False

    def start(self, *_):
        if self.busy:
            return
        b = self.text.get_buffer()
        txt = b.get_text(b.get_start_iter(), b.get_end_iter(), True).strip()
        if not self.src or not txt:
            self.msg("Choose audio and enter its exact transcript.")
            return
        try:
            self.save()
        except Exception as e:
            self.msg(e)
            return
        self.stop()
        self.result = None
        self.busy = True
        self.run.set_sensitive(False)
        self.status.set_text("Preparing audio…")
        self.bar.set_fraction(0)
        p, g, r, f = [s.get_value() for s in self.params]
        lang = self.lang.get_active_text()
        model = "english_mfa" if lang == "English" else "czech_mfa"
        target = (
            "0" if self.keep.get_active() else str(round(self.seconds.get_value(), 1))
        )
        transcript = Path(self.tmp.name) / "transcript.txt"
        transcript.write_text(txt)
        dest = Path(self.tmp.name) / "preview.wav"
        dest.unlink(missing_ok=True)
        src = self.src

        inside="1" if self.inside.get_active() else "0"
        def work():
            try:
                proc = subprocess.Popen(
                    [
                        str(HERE / "run-worker"),
                        str(src),
                        str(transcript),
                        model,
                        *map(str, (p / 1000, g / 1000, r, f / 1000)),
                        str(dest),
                        target, inside,
                    ],
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                )
                last = ""
                final = None
                for line in proc.stdout:
                    last = line
                    try:
                        k, v = json.loads(line)
                    except Exception:
                        continue
                    if k == "status":
                        GLib.idle_add(self.status.set_text, v)
                    else:
                        final = (k, v)
                proc.wait()
                GLib.idle_add(
                    self.done, *(final or ("error", last or "Worker failed."))
                )
            except Exception as e:
                GLib.idle_add(self.done, "error", str(e))

        threading.Thread(target=work, daemon=True).start()

    def done(self, k, v):
        self.busy = False
        self.run.set_sensitive(True)
        self.bar.set_fraction(1 if k == "done" else 0)
        if k != "done":
            self.jobs = []
            self.batchdir = None
            self.status.set_text("Processing failed")
            self.msg(v)
            return False
        self.result = Path(v[0])
        self.position = 0
        self.playpath = self.result
        self.duration = self.probe(self.result)
        self.seek.set_range(0, max(self.duration, 1))
        self.seek.set_value(0)
        self.status.set_text(
            f"Attenuated {v[1]} gaps ({v[6]} in-sentence) · Pauses {v[3]}/{v[3]+v[4]} · Skipped {v[4]} · See Logs for details."
        )
        if self.batchdir:
            self.summary.append((self.src.name, v[4]))
        if self.batchdir:
            try:
                dest = self.batchdir / (self.src.name + "_cleaned.wav")
                i = 1
                while dest.exists():
                    dest = self.batchdir / (self.src.name + f"_cleaned_{i}.wav")
                    i += 1
                with self.result.open("rb") as fi, dest.open("xb") as fo:
                    shutil.copyfileobj(fi, fo)
                self.next_batch()
            except Exception as e:
                self.jobs = []
                self.batchdir = None
                self.msg(e)
        return False

    def batch(self, *_):
        if self.busy:
            return
        a = self.dialog(
            "Folder with matching audio and TXT files",
            Gtk.FileChooserAction.SELECT_FOLDER,
        )
        if not a:
            return
        jobs = [
            p
            for p in sorted(Path(a).iterdir())
            if p.suffix.lower() in (".wav", ".mp3") and p.with_suffix(".txt").is_file()
        ]
        if not jobs:
            self.msg("No matching audio and TXT pairs.")
            return
        b = self.dialog("Output folder", Gtk.FileChooserAction.SELECT_FOLDER)
        if b:
            self.summary = []
            self.jobs = jobs
            self.batchdir = Path(b)
            self.next_batch()

    def next_batch(self):
        if not self.jobs:
            self.batchdir = None
            self.status.set_text(
                f"Batch complete · {len(self.summary)} files · {sum(n for _,n in self.summary)} paragraph changes skipped · See Logs"
            )
            return
        p = self.jobs.pop(0)
        try:
            self.set_source(p)
            text = p.with_suffix(".txt").read_text(encoding="utf-8-sig")
            if not text.strip():
                raise ValueError("Empty transcript")
            self.text.get_buffer().set_text(text)
            self.start()
        except Exception as e:
            self.jobs = []
            self.batchdir = None
            self.msg(str(p) + " — " + str(e))

    def probe(self, p):
        try:
            return float(
                subprocess.check_output(
                    [
                        "ffprobe",
                        "-v",
                        "error",
                        "-show_entries",
                        "format=duration",
                        "-of",
                        "default=nw=1:nk=1",
                        str(p),
                    ],
                    text=True,
                )
            )
        except Exception:
            return 0

    def play(self, p):
        if not p or self.busy:
            self.msg("Choose or process audio first.")
            return
        self.stop()
        if self.playpath != p:
            self.position = 0
            self.seek.set_value(0)
        self.duration = self.probe(p)
        self.seek.set_range(0, max(1, self.duration))
        self.playpath = p
        self.started = time.monotonic()
        self.player = subprocess.Popen(
            [
                "ffplay",
                "-nodisp",
                "-autoexit",
                "-loglevel",
                "error",
                "-ss",
                str(self.position),
                str(p),
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    def stop(self):
        if self.player and self.player.poll() is None:
            self.position = min(
                self.duration, self.position + time.monotonic() - self.started
            )
            self.player.terminate()
        self.player = None

    def seek_to(self, *_):
        pos = self.seek.get_value()
        active = self.player is not None
        self.stop()
        self.position = pos
        if active:
            self.play(self.playpath)
        return False

    def tick(self):
        if self.busy:
            self.bar.pulse()
        if self.player:
            if self.player.poll() is None:
                self.seek.set_value(
                    min(self.duration, self.position + time.monotonic() - self.started)
                )
            else:
                self.player = None
                self.position = 0
                self.seek.set_value(0)
        fmt = lambda x: f"{int(x)//60}:{int(x)%60:02d}"
        self.clock.set_text(fmt(self.seek.get_value()) + " / " + fmt(self.duration))
        return True

    def export(self, fmt):
        if self.busy or not self.result:
            self.msg("Process audio first.")
            return
        p = self.dialog(
            "Export " + fmt.upper(),
            Gtk.FileChooserAction.SAVE,
            name=self.src.stem + "_cleaned." + fmt,
        )
        if not p:
            return
        p = Path(p)
        p = p if p.suffix.lower() == "." + fmt else p.with_name(p.name + "." + fmt)
        if p.exists() or p.is_symlink():
            self.msg("Choose a new filename. Existing files are protected.")
            return
        if p.resolve() in (self.src.resolve(), self.result.resolve()):
            self.msg("Choose a different output file.")
            return
        try:
            if fmt == "wav":
                with self.result.open("rb") as fi, p.open("xb") as fo:
                    shutil.copyfileobj(fi, fo)
            else:
                subprocess.run(
                    [
                        "ffmpeg",
                        "-v",
                        "error",
                        "-n",
                        "-i",
                        str(self.result),
                        "-c:a",
                        "libmp3lame",
                        "-q:a",
                        "0",
                        str(p),
                    ],
                    check=True,
                )
            self.status.set_text("Saved: " + str(p))
        except Exception as e:
            self.msg(e)

    def close(self, *_):
        if self.busy:
            self.msg("Wait for processing to finish.")
            return True
        self.save()
        self.stop()
        self.tmp.cleanup()
        Gtk.main_quit()
        return False


if __name__ == "__main__":
    GLib.set_prgname("superko-audio-cleaner-v5")
    GLib.set_application_name("Superko Audio Cleaner")
    a = App()
    a.show_all()
    Gtk.main()
SUPERKO_FILE_END
cat > "$stage/worker.py" <<'SUPERKO_FILE_END'
"""Superko 5.5.0. All edit coordinates are source frames."""

import sys, os, json, subprocess, tempfile, logging, re, unicodedata, shutil, bisect
from pathlib import Path
from importlib import metadata
import numpy as np
import soundfile as sf
from praatio import textgrid

BASE = Path.home() / "Superko-Audio-Cleaner"
RATE = 16000
BLOCK = 65536


def event(k, v):
    print(json.dumps([k, v]), flush=True)


def tokens(s):
    return re.findall(
        r"[^\W_]+(?:'[^\W_]+)*",
        unicodedata.normalize("NFC", s).casefold().replace("’", "'"),
    )


def parse(s):
    # A blank line separates paragraphs. With no blank lines, one line per paragraph.
    s = s.strip().replace("\r\n", "\n").replace("\r", "\n").replace("\u2029", "\n\n")
    parts = re.split(r"\n[ \t]*\n+", s)
    if len(parts) == 1:
        parts = s.splitlines()
    words = []
    boundaries = set()
    for part in parts:
        w = tokens(part)
        if not w:
            continue
        if words:
            boundaries.add(len(words))
        words.extend(w)
    if not words:
        raise ValueError("No transcript words.")
    return words, boundaries


def copy_frames(src, out, n):
    while n:
        buf = src.read(min(BLOCK, n), dtype="float32", always_2d=True)
        if not len(buf):
            raise EOFError("Truncated audio")
        out.write(buf)
        n -= len(buf)


def compact(path, proxy, pad=3200):
    # Retain both acoustic edges. No alteration of the export source.
    cuts = []
    last = None
    offset = 0
    with sf.SoundFile(path) as src:
        for x in src.blocks(blocksize=BLOCK, dtype="int16"):
            ix = np.flatnonzero((x > 1) | (x < -1)) + offset
            offset += len(x)
            if not len(ix):
                continue
            if last is not None:
                ix = np.r_[last, ix]
            for i in np.flatnonzero(np.diff(ix) > RATE):
                cuts.append((int(ix[i]) + pad, int(ix[i + 1]) - pad))
            last = int(ix[-1])
        if last is None:
            raise ValueError("No signal in mono analysis track.")
        src.seek(0)
        seams = []
        removed = [0]
        with sf.SoundFile(proxy, "w", RATE, 1, subtype="PCM_16") as out:
            for a, b in cuts:
                copy_frames(src, out, a - src.tell())
                seams.append(out.tell())
                removed.append(removed[-1] + b - a)
                src.seek(b)
            copy_frames(src, out, len(src) - src.tell())
    return seams, removed


def grid_words(grid, expected, mapping, duration):
    tg = textgrid.openTextgrid(str(grid), includeEmptyIntervals=True)
    if abs(tg.maxTimestamp - duration) > 0.06:
        raise ValueError("Wrong TextGrid duration")
    tier = next(n for n in tg.tierNames if n.lower().split()[-1] == "words")
    entries = [
        (a, b, l.strip())
        for a, b, l in tg.getTier(tier).entries
        if l.strip() not in ("", "<eps>", "<sil>")
    ]
    seams, removed = mapping

    def back(t):
        i = round(t * RATE)
        return (i + removed[bisect.bisect_right(seams, i)]) / RATE

    result = []
    idx = 0
    for a, b, label in entries:
        unknown = label.lower() in ("<unk>", "<oov>", "[unk]", "<spn>")
        fields = [None] if unknown else tokens(label)
        if not fields or idx + len(fields) > len(expected):
            raise ValueError("Extra word in alignment")
        if not unknown and fields != expected[idx : idx + len(fields)]:
            raise ValueError(f"TextGrid mismatch at word {idx+1}")
        if not 0 <= a < b <= duration + 0.02 or (
            result and back(a) < result[-1][1] - 0.001
        ):
            raise ValueError("Invalid interval")
        if back(b) - back(a) > max(2.5, 0.30 * len(label)):
            raise ValueError(f"Unreliable alignment at word {idx+1}")
        if len(fields) != 1:
            raise ValueError("Ambiguous multiword label")
        result.append((back(a), back(b), unknown))
        idx += 1
    if idx != len(expected) or all(x[2] for x in result):
        raise ValueError("Incomplete word coverage")
    for a, b, _ in entries:
        i = bisect.bisect_right(seams, a * RATE)
        if i < len(seams) and seams[i] < b * RATE:
            raise ValueError("Word straddles removed silence")
    return result


def command(cmd, log, env=None):
    logging.info("command %s", cmd)
    with open(log, "ab") as stream:
        subprocess.run(
            list(map(str, cmd)),
            stdout=stream,
            stderr=subprocess.STDOUT,
            env=env,
            check=True,
        )


def align(tmp, logs, model, words):
    mfa = Path(sys.executable).parent / "mfa"
    models = (
        Path(os.environ.get("MFA_ROOT_DIR", "~/Documents/MFA")).expanduser()
        / "pretrained_models"
    )
    env = dict(
        os.environ,
        OPENBLAS_NUM_THREADS="1",
        OMP_NUM_THREADS="1",
        MKL_NUM_THREADS="1",
        HF_HUB_OFFLINE="1",
    )
    if not models.is_dir():
        raise ValueError("Local MFA models not found")
    for kind in ("acoustic", "dictionary", "g2p"):
        for path in (models / kind).glob(model + ".*"):
            logging.info("%s %d bytes", path, path.stat().st_size)
            if kind == "acoustic" and path.suffix == ".zip":
                import zipfile

                with zipfile.ZipFile(path) as z:
                    for n in z.namelist():
                        if Path(n).name in ("meta.json", "meta.yaml"):
                            logging.info(
                                "Acoustic metadata: %s", z.read(n).decode()[:3500]
                            )
    inp = tmp / "corpus"
    inp.mkdir()
    wav = inp / "audio.wav"
    lab = inp / "audio.lab"
    lab.write_text(" ".join(words), encoding="utf8")
    mapping = compact(tmp / "mono.wav", wav)
    duration = sf.info(wav).duration
    (logs / "mapping.json").write_text(json.dumps(mapping))
    cfg = tmp / "config.yaml"
    cfg.write_text("beam: 30\nretry_beam: 100\n")
    results = []
    for mode in ("align_one", "align", "rescue"):
        if len(results) == 2:
            break
        if mode == "rescue":
            if not results:
                break
            wav.unlink()
            mapping = compact(tmp / "mono.wav", wav, pad=1900)
            (logs / "rescue-map.json").write_text(json.dumps(mapping))
            duration = sf.info(wav).duration
            cfg.write_text("beam: 36\nretry_beam: 120\nacoustic_scale: 0.065\n")
        event("status", "Checking speech · " + mode + " · " + logs.name)
        root = tmp / mode
        root.mkdir()
        (root / "pretrained_models").symlink_to(
            models.resolve(), target_is_directory=True
        )
        env["MFA_ROOT_DIR"] = str(root)
        out = tmp / "out"
        if mode != "align":
            grid = tmp / (mode + ".TextGrid")
            cmd = [mfa, "align_one", wav, lab, model, model, grid, "--no_tokenization"]
        else:
            grid = out / "audio.TextGrid"
            cmd = [mfa, mode, inp, model, model, out, "--num_jobs", "1"]
        try:
            command(
                cmd + ["--clean", "--config_path", cfg], logs / (mode + ".log"), env
            )
            shutil.copyfile(grid, logs / (mode + ".TextGrid"))
            result = grid_words(grid, words, mapping, duration)
            logging.info(
                "%s accepted %d words %d unknown",
                mode,
                len(result),
                sum(x[2] for x in result),
            )
            results.append(result)
        except Exception:
            logging.exception("Rejected %s", mode)
        finally:
            for p in root.rglob("*.log"):
                dest = logs / mode / p.relative_to(root)
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(p, dest)
    if not results:
        raise ValueError("No verified word alignment. No audio exported.")
    return results


def silent_span(x, sr, need):
    # Require a contiguous very quiet region in every channel, before reduction.
    q = max(1, round(0.005 * sr))
    n = len(x) // q
    if not n:
        return None
    peaks = np.abs(x[: n * q].reshape(n, -1)).max(axis=1)
    edges = np.flatnonzero(np.diff(np.r_[False, peaks <= 0.0001, False].astype(int)))
    spans = [
        (a * q, b * q) for a, b in edges.reshape(-1, 2) if (b - a) * q >= need + 4 * q
    ]
    if not spans:
        return None
    a, b = max(spans, key=lambda e: e[1] - e[0])
    return (a + b - need) // 2


def risky(x, sr):
    """Conservative veto on loud, periodic or sibilant material in a proposed gap."""
    if np.max(np.abs(x)) >= 0.1:
        return True
    n = round(sr * 0.032)
    if len(x) < n:
        return True
    win = np.hanning(n)
    freq = np.fft.rfftfreq(n, 1 / sr)
    for ch in x.T:
        frames = np.lib.stride_tricks.sliding_window_view(ch, n)[:: n // 2]
        active = frames[np.max(np.abs(frames), axis=1) > 0.002]
        for frame in active:
            power = np.abs(np.fft.rfft(frame * win)) ** 2
            energy = power.sum()
            if energy <= 1e-12:
                continue
            if power[freq > 4800].sum() > 0.58 * energy:
                return True
            corr = np.fft.irfft(power, n=n)
            if np.max(corr[round(sr / 420) : round(sr / 85)]) > 0.55 * corr[0]:
                return True
    return False


def isolated_air(x, sr):
    """Only isolated low-energy unvoiced tails that lead into long silence."""
    step = round(0.01 * sr)
    blocks = x[: len(x) // step * step].reshape(-1, step, x.shape[1])
    rms = np.sqrt(np.mean(blocks**2, axis=1).max(axis=1))
    peaks = np.max(np.abs(blocks), axis=(1, 2))
    edges = np.flatnonzero(np.diff(np.r_[False, peaks < 0.00015, False].astype(int)))
    for end, stop in edges.reshape(-1, 2):
        if stop - end < 45 or end < 12:
            continue
        valleys = np.flatnonzero(rms[:end] < 0.0012)
        valleys = valleys[valleys < end - 8]
        if not len(valleys):
            continue
        start = int(valleys[-1])
        if not 10 <= end - start <= 85:
            continue
        if max(rms[start:end]) > 0.032 or max(rms[start:end]) < 0.0018:
            continue
        if max(peaks[start:end]) > 0.115:
            continue
        lo = max(0, start - 3) * step
        hi = int(end + 4) * step
        if np.max(rms[lo // step : start + 1]) > 0.003:
            continue
        n = round(0.032 * sr)
        win = np.hanning(n)
        hz = np.fft.rfftfreq(n, 1 / sr)
        unsafe = False
        for channel in x[lo:hi].T:
            frames = np.lib.stride_tricks.sliding_window_view(channel, n)[::step]
            streak = 0
            for frame in frames:
                if np.mean(frame**2) < 0.001**2:
                    streak = 0
                    continue
                power = abs(np.fft.rfft(frame * win)) ** 2
                corr = np.fft.irfft(power, n=n)
                harmonic = max(corr[round(sr / 420) : round(sr / 85)]) / max(
                    corr[0], 1e-15
                )
                streak = streak + 1 if harmonic > 0.55 else 0
                if (
                    streak >= 3
                    or harmonic > 0.75
                    or power[hz > 4800].sum() > 0.58 * power.sum()
                ):
                    unsafe = True
                    break
            if unsafe:
                break
        if not unsafe:
            return lo, hi
    return None


def sentence_air(signal, sr):
    """Check a whole interword gap before reducing any of it."""
    if sr < 12000 or len(signal)<.21*sr or len(signal)>1.15*sr:
        return False
    step=round(.01*sr)
    blocks=signal[:len(signal)//step*step].reshape(-1,step,signal.shape[1])
    level=np.sqrt(np.mean(blocks**2,axis=1)).max(axis=1)
    peak=float(level.max())
    if not .002<peak<.032 or np.abs(signal).max()>.11:
        return False
    # Require a rise and fall. Reject sustained noise and multiple events.
    if min(level[:5])>peak*.45 or min(level[-3:])>peak*.65:
        return False
    smooth=np.median(np.lib.stride_tricks.sliding_window_view(level,3),axis=1)
    active=np.flatnonzero(smooth>max(.001,peak*.30))
    if len(active)<8 or np.max(np.diff(active))>5:
        return False
    n=round(.032*sr)
    win=np.hanning(n)
    hz=np.fft.rfftfreq(n,1/sr)
    for ch in signal.T:
        frames=np.lib.stride_tricks.sliding_window_view(ch,n)[::step]
        streak=0
        for frame in frames:
            if np.mean(frame**2)<.0015**2:continue
            power=np.abs(np.fft.rfft(frame*win))**2
            energy=power.sum()
            if energy<=1e-12:continue
            if power[hz>4600].sum()>.40*energy:
                return False
            corr=np.fft.irfft(power,n=n)
            h=max(corr[round(sr/440):round(sr/85)])/max(corr[0],1e-14)
            streak=streak+1 if h>.52 or (h>.38 and power[hz<330].sum()>.65*energy) else 0
            if streak>=3 or h>.72:return False
    return True


def quiet_core(x, sr, margin):
    """Find a long low-energy valley and protect voiced edges on every channel."""
    step = round(sr * .01)
    n = len(x)//step
    if n < 28 or sr < 12000 or n > 6000:
        return None
    z = x[:n*step].reshape(n, step, -1)
    rms = np.sqrt(np.mean(z*z, axis=1)).max(axis=1)
    peaks = np.max(np.abs(z), axis=(1,2))
    quiet = (rms < .018) & (peaks < .085)
    edges = np.flatnonzero(np.diff(np.r_[False,quiet,False].astype(int)))
    a,b = max(edges.reshape(-1,2), key=lambda ab: ab[1]-ab[0], default=(0,0))
    a,b = int(a),int(b)
    if b-a < 27:
        return None
    lo = max(margin, (a+4)*step)
    hi = min(len(x)-margin, (b-4)*step)
    if hi-lo < 10*step:
        return None
    # Five consecutive quiet frames, away from the protected ends.
    scores = np.convolve(rms[lo//step+1:hi//step], np.ones(5)/5, 'valid')
    k = int(scores.argmin())
    if scores[k] > .0045:
        return None
    pos = (lo//step+1+k)*step+step*5//2
    if not safe_air(x[pos-2*step:pos+2*step], sr):
        return None
    return lo, hi, pos


def safe_air(x, sr):
    # Veto sustained pitches and sibilants, including quiet speech.
    n = round(sr*.032)
    win = np.hanning(n)
    hz = np.fft.rfftfreq(n, 1/sr)
    for ch in x.T:
        streak = 0
        for frame in np.lib.stride_tricks.sliding_window_view(ch,n)[::round(.01*sr)]:
            if np.mean(frame**2) < .002**2:
                streak = 0
                continue
            power = abs(np.fft.rfft(frame*win))**2
            corr = np.fft.irfft(power,n=n)
            h = np.max(corr[round(sr/440):round(sr/85)])/max(corr[0],1e-15)
            streak = streak+1 if h > .52 else 0
            if streak >= 3 or h > .78 or power[hz>4700].sum() > .55*power.sum():
                return False
    return True


def render(path, dest, results, boundaries, target, params, report, inside=False):
    p, g, r, f = params
    if target and not 1 <= target <= 10:
        raise ValueError("Invalid target")
    edited = skipped = count = shift = total = 0
    with sf.SoundFile(path) as src:
        sr = src.samplerate
        fmt = (
            "RF64"
            if (len(src) + len(boundaries) * target * sr) * src.channels * 4
            > 4200000000
            else "WAV"
        )
        with sf.SoundFile(
            dest, "w", sr, src.channels, format=fmt, subtype="FLOAT"
        ) as out:
            primary = results[0]
            for i in range(1, len(primary)):
                pairs = [(v[i - 1], v[i]) for v in results]
                left, right = pairs[0]
                start = round(left[1] * sr)
                end = round(right[0] * sr)
                change = bool(target and i in boundaries)
                if not change and end - start < g * sr:
                    continue
                unknown = any(l[2] or h[2] for l, h in pairs)
                spread = max(
                    max(abs(l[1] - left[1]), abs(h[0] - right[0])) for l, h in pairs
                )
                certain = len(results) > 1 and spread <= 0.120001 and not unknown
                guard = round(max(p, 0.1 if certain else 0.20) * sr)
                a = round(max(l[1] for l, h in pairs) * sr) + guard
                b = round(min(h[0] for l, h in pairs) * sr) - guard
                short = inside and i not in boundaries and end-start<=1.15*sr
                if short:
                    if not certain or spread>.09 or r<=0:continue
                    # Require both alignments and inspect the unmodified gap.
                    first=round(max(l[1] for l,h in pairs)*sr)
                    last=round(min(h[0] for l,h in pairs)*sr)
                    if first<src.tell() or last-first<g*sr or last>len(src):continue
                    here=src.tell()
                    src.seek(first)
                    gap=src.read(last-first,dtype="float32",always_2d=True)
                    src.seek(here)
                    if not sentence_air(gap,sr):continue
                    # Separate short-gap margin. Expand when protection is raised.
                    pad=round(max(.025,p-.055)*sr)
                    a,b=first+pad,last-pad
                row = dict(
                    word=i,
                    start=start,
                    end=end,
                    output_start=start + shift,
                    spread=spread,
                    unknown=unknown,
                )
                core = None
                # Extensions only. Never discard source audio on this route.
                if change and len(pairs)>=2 and target*sr > end-start:
                    options = [(start,end)]
                    if end-start < .25*sr:
                        options += [(round(l[1]*sr),round(h[0]*sr)) for l,h in pairs[1:]
                                    if abs(l[1]-left[1])<=2 and abs(h[0]-right[0])<=2]
                    for u,v in options:
                        if not (src.tell()<=u<v<=len(src) and .35*sr<=v-u<min(target,60)*sr):
                            continue
                        here = src.tell()
                        src.seek(u)
                        probe = src.read(v-u,dtype="float32",always_2d=True)
                        src.seek(here)
                        if not np.isfinite(probe).all():
                            raise ValueError("Invalid samples")
                        core = quiet_core(probe,sr,round(max(.10,p)*sr))
                        if core is not None:
                            start,end = u,v
                            a,b = u+core[0],u+core[1]
                            row.update(start=u,end=v,output_start=u+shift,method="quiet_core",
                                       alternate=(u,v)!=options[0])
                            break
                if (
                    b - a < round(0.025 * sr)
                    or b - a > sr * 60
                    or (core is None and spread > 0.300001)
                    or a < src.tell()
                    or b > len(src)
                ):
                    skipped += int(change)
                    row["skip"] = "uncertain boundaries or no room"
                    report.append(row)
                    continue
                copy_frames(src, out, a - src.tell())
                x = src.read(b - a, dtype="float32", always_2d=True)
                if not np.isfinite(x).all():
                    raise ValueError("Invalid audio samples")
                delta = round(target * sr) - (end - start) if change else 0
                pos = silent_span(x, sr, max(0, -delta)) if delta else None
                # A wide confirmed digital silence permits a silent splice even by an
                # unknown token. Never reduce the gain of that uncertain region.
                verified_silence = (
                    len(results) > 1
                    and spread <= 0.120001
                    and len(x) > sr
                    and silent_span(x, sr, max(0, -delta) + round(0.45 * sr))
                    is not None
                )
                if core is not None:
                    pos = core[2]-core[0]
                elif delta and (pos is None or not (certain or verified_silence)):
                    skipped += 1
                    row["skip"] = "insufficient silence or uncertain word"
                    delta = 0
                if change and "skip" not in row:
                    edited += 1
                region = None
                if core is not None:
                    if r>0 and end-start>=g*sr and safe_air(x,sr):
                        region = (0,len(x))
                elif short:
                    row["in_sentence"]=True
                    region=(0,len(x))
                elif r > 0 and end - start >= g * sr and len(results) >= 2:
                    if len(x) > sr and not (certain and not risky(x, sr)):
                        region = isolated_air(x, sr)
                    if region is None and certain and not risky(x, sr):
                        # Do not truncate a breath that crosses the protected margin.
                        edge = round(0.012 * sr)
                        if (
                            len(x) > sr
                            or max(
                                np.sqrt(np.mean(part**2, axis=0)).max()
                                for part in (x[:edge], x[-edge:])
                            )
                            < 0.003
                        ):
                            region = (0, len(x))
                if region is not None:
                    lo, hi = region
                    part = x[lo:hi]
                    fade = min(max(round(f * sr), round(0.005 * sr)), len(part) // 2)
                    gain = 10 ** (-(min(r,22) if short else r) / 20)
                    ramp = np.linspace(1, gain, fade, dtype="float32")[:, None]
                    part[:fade] *= ramp
                    part[-fade:] *= ramp[::-1]
                    part[fade:-fade] *= gain
                    total += len(part)
                    count += 1
                    row["attenuation"] = [int(a + lo), int(a + hi)]
                if delta:
                    j = pos + max(0, -delta)
                    n = round(0.004 * sr)
                    ramp = np.linspace(1, 0, n, dtype="float32")[:, None]
                    x[pos - n : pos] *= ramp
                    x[j : j + n] *= ramp[::-1]
                    out.write(x[:pos])
                    if delta > 0:
                        out.write(np.zeros((delta, src.channels), dtype="float32"))
                    out.write(x[j:])
                    row["splice"] = [int(a + pos), int(a + j), delta]
                    shift += delta
                else:
                    out.write(x)
                row["output_end"] = end + shift
                report.append(row)
            copy_frames(src, out, len(src) - src.tell())
            if out.tell() != len(src) + shift:
                raise ValueError("Output frame count mismatch")
    return count, total / sr, edited, skipped


def main():
    os.umask(0o077)
    root = BASE / "logs"
    root.mkdir(parents=True, exist_ok=True)
    import datetime

    logs = Path(
        tempfile.mkdtemp(
            prefix=datetime.datetime.now().strftime("%Y%m%d-%H%M%S-"), dir=root
        )
    )
    logging.basicConfig(
        filename=logs / "run.log", level=logging.INFO, format="%(asctime)s %(message)s"
    )
    try:
        src, txt, model = sys.argv[1:4]
        dest = Path(sys.argv[8])
        if dest.exists() or dest.is_symlink():
            raise ValueError("Output already exists")
        for name in (
            "montreal-forced-aligner",
            "kalpy",
            "numpy",
            "soundfile",
            "praatio",
        ):
            try:
                logging.info("%s %s", name, metadata.version(name))
            except metadata.PackageNotFoundError:
                records = list((Path(sys.prefix) / "conda-meta").glob(name + "-*.json"))
                logging.info("%s conda: %s", name, [p.stem for p in records])
        words, bounds = parse(Path(txt).read_text(encoding="utf-8-sig"))
        params = list(map(float, sys.argv[4:8]))
        target = float(sys.argv[9])
        logging.info(
            "params %s target %s boundaries %s", params, target, sorted(bounds)
        )
        with tempfile.TemporaryDirectory(dir=dest.parent) as folder:
            tmp = Path(folder)
            original = tmp / "original.wav"
            tmpout = tmp / "ready.wav"
            common = [
                "ffmpeg",
                "-nostdin",
                "-v",
                "error",
                "-xerror",
                "-i",
                src,
                "-map",
                "0:a:0",
            ]
            command(
                common
                + ["-ar", "16000", "-ac", "1", "-c:a", "pcm_s16le", tmp / "mono.wav"],
                logs / "decode.log",
            )
            results = align(tmp, logs, model, words)
            if len(results) < 2:
                raise ValueError("Only one alignment passed. No edits made.")
            event("status", "Verifying pauses and rendering…")
            command(
                common + ["-c:a", "pcm_f32le", "-rf64", "auto", original],
                logs / "decode.log",
            )
            if (
                abs(sf.info(original).duration - sf.info(tmp / "mono.wav").duration)
                > 0.005
            ):
                raise ValueError("Audio duration mismatch")
            report = []
            stats = render(original, tmpout, results, bounds, target, params, report, sys.argv[10:11]==["1"])
            (logs / "edits.json").write_text(json.dumps(report, indent=2))
            os.link(tmpout, dest)
            event("done", [str(dest), *stats, str(logs), sum(bool(row.get("in_sentence")) for row in report)])
    except Exception as exc:
        logging.exception("Processing failed")
        event("error", str(exc)[:220] + "\nLogs: " + str(logs))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
SUPERKO_FILE_END
cat > "$stage/test_audio.py" <<'SUPERKO_FILE_END'
import unittest, tempfile
from pathlib import Path
import numpy as np
import soundfile as sf
from worker import sentence_air, isolated_air, parse, render, compact, risky, grid_words
from praatio import textgrid


class Tests(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.addCleanup(self.d.cleanup)
        self.a = Path(self.d.name) / "a.wav"
        self.b = Path(self.d.name) / "b.wav"

    def example(self, gap, target, noise=0, uncertain=False, bounds=True, sr=44100):
        rng = np.random.default_rng(9)
        n = round(sr * gap)
        voice = rng.uniform(-0.3, 0.3, (sr, 2)).astype("float32")
        x = np.concatenate([voice, np.full((n, 2), noise, dtype="float32"), voice])
        sf.write(self.a, x, sr, subtype="FLOAT")
        v = [(0, 1, False), (1 + gap, 2 + gap, False)]
        w = [(0, 1, False), (1 + gap + 0.2, 2 + gap, False)] if uncertain else v
        result = render(
            self.a,
            self.b,
            [v, w],
            {1} if bounds else set(),
            target,
            [0.08, 0.25, 40, 0.025],
            [],
        )
        y, r = sf.read(self.b, dtype="float32")
        self.assertEqual(r, sr)
        self.assertTrue(
            np.array_equal(y[:sr], voice) and np.array_equal(y[-sr:], voice)
        )
        wanted = target if result[2] else gap
        self.assertEqual(len(y), sr * 2 + round(wanted * sr))
        return result

    def test_local(self):
        sr = 16000
        x = np.zeros((sr * 2, 2), dtype="float32")
        x[:2000, 0] = 0.2 * np.sin(np.arange(2000) * 0.07)
        x[5000:9000, 1] = np.random.default_rng(2).normal(0, 0.006, 4000)
        a, b = isolated_air(x, sr)
        self.assertTrue(2000 < a < 5000 and b > 9000)
        x[5000:9000, 0] = 0.02 * np.sin(np.arange(4000) * 0.07)
        self.assertIsNone(isolated_air(x, sr))

    def test_touching(self):
        sr = 16000
        x = np.zeros((sr * 3, 1), dtype="float32")
        x[:9000, 0] = 0.01 * np.sin(np.arange(9000) * 0.08)
        self.assertIsNone(isolated_air(x, sr))

    def test_vocal_veto(self):
        for hz in [145,260,6700]:
            t=np.arange(16000)/16000
            y=.017*np.sin(2*np.pi*hz*t)*np.hanning(len(t))
            self.assertFalse(sentence_air(y[:,None],16000))

    def test_quiet_and_loud(self):
        for v in [0,.002,.3]:
            self.assertFalse(sentence_air(np.full((18000,2),v),44100))

    def test_breath_switch(self):
        sr=16000
        n=sr//2
        noise=np.random.default_rng(53).normal(0,.01,n)
        noise=np.convolve(noise,[.25,.5,.25],mode="same")*np.hanning(n)
        x=np.r_[np.full(sr,.25),noise,np.full(sr,.25)].astype("float32")
        sf.write(self.a,x,sr,subtype="FLOAT")
        seq=[(0,1,False),(1.5,2.5,False)]
        uncertain=[(0,1,True),seq[1]]
        for variants,enabled,expect in [([seq,seq],True,True),([seq,uncertain],True,False)]:
            rows=[]
            render(self.a,self.b,variants,set(),0,[.08,.25,40,.025],rows,enabled)
            y,_=sf.read(self.b)
            self.assertEqual(any(k.get("in_sentence") for k in rows),expect)
            np.testing.assert_array_equal(y[:sr+400],x[:sr+400])
            np.testing.assert_array_equal(y[-sr-400:],x[-sr-400:])

    def test_extend(self):
        self.assertEqual(self.example(1.5, 5)[2:], (1, 0))

    def test_shorten(self):
        self.assertEqual(self.example(7, 3)[2:], (1, 0))

    def test_keep(self):
        self.assertEqual(self.example(1.5, 0)[2:], (0, 0))

    def test_inner(self):
        self.assertEqual(self.example(7, 3, bounds=False)[2:], (0, 0))

    def test_mismatch(self):
        self.assertEqual(self.example(7, 3, uncertain=True)[3], 1)

    def test_no_room(self):
        self.assertEqual(self.example(0.06, 3)[3], 1)

    def test_loud(self):
        self.assertEqual(self.example(7, 3, 0.2)[3], 1)

    def test_tenths(self):
        for t in (1, 2.7, 10):
            self.assertEqual(self.example(2, t, sr=48000)[2], 1)

    def test_structure(self):
        self.assertEqual(
            parse("Žít!\r\n dál.\r\n\r\nI’m here. "),
            (["žít", "dál", "i'm", "here"], {2}),
        )
        self.assertEqual(parse("Mír.\nLáska.")[1], {1})

    def test_voice(self):
        for hz in [160, 300, 6200]:
            self.assertTrue(
                risky(
                    (0.01 * np.sin(np.arange(44100) * hz * 2 * np.pi / 44100))[:, None],
                    44100,
                )
            )

    def test_map(self):
        x = np.r_[np.ones(16000) * 0.2, np.zeros(48000), np.ones(16000) * 0.3]
        sf.write(self.a, x, 16000)
        seams, offset = compact(self.a, self.b)
        self.assertEqual(len(seams), 1)
        self.assertEqual(sf.info(self.b).frames + offset[-1], len(x))

    def test_multiple(self):
        s = 16000
        v = np.random.default_rng(2).normal(0, 0.1, s).astype("float32")
        sf.write(
            self.a, np.r_[v, np.zeros(7 * s), v, np.zeros(2 * s), v], s, subtype="FLOAT"
        )
        seq = [(0, 1, False), (8, 9, False), (11, 12, False)]
        edits = []
        render(self.a, self.b, [seq, seq], {1, 2}, 3, [0.08, 0.25, 40, 0.025], edits)
        y, _ = sf.read(self.b)
        self.assertEqual(len(y), 9 * s)
        for i in [0, 4, 8]:
            self.assertTrue(np.array_equal(y[i * s : (i + 1) * s], v))
        self.assertEqual([r["output_end"] for r in edits], [4 * s, 8 * s])

    def test_wrong_text(self):
        tg = textgrid.Textgrid()
        tg.addTier(textgrid.IntervalTier("words", [(0, 1, "one")], 0, 1))
        p = str(self.a) + ".TextGrid"
        tg.save(p, format="long_textgrid", includeBlankSpaces=True)
        with self.assertRaises(ValueError):
            grid_words(p, ["two"], ([], [0]), 1)


if __name__ == "__main__":
    unittest.main()
SUPERKO_FILE_END
cat > "$stage/start" <<'SUPERKO_FILE_END'
#!/bin/bash
set -eu
umask 077
mkdir -p "$HOME/Superko-Audio-Cleaner/logs"
exec /usr/bin/python3 "$(dirname "$0")/app.py" >>"$HOME/Superko-Audio-Cleaner/logs/gui.log" 2>&1
SUPERKO_FILE_END
cat > "$stage/run-worker" <<'SUPERKO_FILE_END'
#!/bin/bash
set -eu
export MAMBA_ROOT_PREFIX="$HOME/micromamba"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1
exec "$HOME/.local/bin/micromamba" run -n superko-v4 python "$(dirname "$0")/worker.py" "$@"
SUPERKO_FILE_END
cat > "$stage/icon.svg" <<'SUPERKO_FILE_END'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs><linearGradient id="g" x2="1" y2="1"><stop stop-color="#239b83"/><stop offset="1" stop-color="#105747"/></linearGradient></defs><rect x="8" y="10" width="112" height="112" rx="27" fill="#123e36"/><rect x="8" y="6" width="112" height="112" rx="27" fill="url(#g)"/><path d="M23 63h12l9-19 12 39 12-54 12 48 10-14h15" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/><path d="M99 20l3 8 8 3-8 3-3 8-3-8-8-3 8-3z" fill="#f4cf79"/></svg>
SUPERKO_FILE_END
cat > "$stage/test_pauses.py" <<'SUPERKO_FILE_END'
import unittest
import numpy as np
from test_audio import Tests as Base
from worker import quiet_core

class Cases(unittest.TestCase):
    def test_noise(self):
        self.assertEqual(Base.example(self,1.1,6.9,.0006)[2:],(1,0))
    setUp=Base.setUp
    def test_noisy_speech(self):
        signal = .005*np.sin(np.arange(44100)*2*np.pi*220/44100)
        self.assertIsNone(quiet_core(signal[:,None],44100,4410))
    def test_stereo(self):
        z=np.zeros((44100,2))
        z[:,1]=.2
        self.assertIsNone(quiet_core(z,44100,4410))
SUPERKO_FILE_END
(cd "$stage" && sha256sum -c -) <<'HASHES'
db7837cc6b6bbd31f4ba1b0ec45d800edf1ab4619f2770af8ead3cb591cc7022  app.py
474b43cc9fdb41f715b316242a5e6d8f373ff354beadb2ada18bb0e69ef55b05  worker.py
35c4c013db50cf80109a7ccdc44335fd3d352a820f968f8ca9fd75d5623d4fdf  test_audio.py
6a78ef75dc0bc3b31cdade758e397a1974514fc0774098feea24afddba15a80e  start
bd599b7d801869509ac76cd3a1acf2680aaeaaa0025bd76a851db20bd7a8f3e2  run-worker
c7a5577523738ed525044cab0ab89cee639db43f168e0e2e1fdf5e217a141882  icon.svg
4a3269a983d28f1e1d876adbb0ce15ac1cee8d067896e24682fd4223b2b2f8a3  test_pauses.py
HASHES
chmod 700 "$stage/run-worker" "$stage/start"
/usr/bin/python3 -m py_compile "$stage/app.py" "$stage/worker.py"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
(cd "$stage" && "$mm" run -n superko-v4 python -m unittest test_audio test_pauses.Cases)
"$mm" run -n superko-v4 python - <<'PY' | tee "$backup/components.txt"
import json,sys,os,zipfile,hashlib
from pathlib import Path
from importlib.metadata import version
print(sys.version)
import kalpy, numpy, soundfile, praatio
v=version('montreal-forced-aligner')
print('MFA',v)
if not v.startswith('3.4.'):raise SystemExit('Očekávám MFA 3.4.x. Původní aplikace zůstala zachována.')
for path in (Path(sys.prefix)/'conda-meta').glob('*.json'):
 if path.name.startswith(('kalpy-','kaldi-','praatio-','numpy-','pysoundfile-')):print(path.stem)
models=Path(os.getenv('MFA_ROOT_DIR','~/Documents/MFA')).expanduser()/'pretrained_models'
for lang in ['czech_mfa','english_mfa']:
 for folder,ext in [('dictionary','.dict'),('acoustic','.zip')]:
  p=models/folder/(lang+ext)
  if not p.is_file():
   raise SystemExit('Chybí '+str(p))
  if ext=='.zip':
   with zipfile.ZipFile(p) as z:
    if z.testzip():raise SystemExit('Poškozený model '+str(p))
  h=hashlib.sha256()
  with p.open('rb') as f:
   for block in iter(lambda:f.read(1048576),b''):h.update(block)
  print(p,h.hexdigest())
PY
if [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
 (cd "$stage" && /usr/bin/python3 - <<'PY'
from app import App,Gtk
a=App()
a.show_all()
assert a.seconds.get_adjustment().get_upper()==10
assert a.seconds.get_adjustment().get_lower()==1
assert a.profile.get_active_text() in ('Custom','Standard','Gentle','Aggressive')
a.tmp.cleanup()
a.destroy()
PY
 )
fi
if [[ -e "$old" ]]; then mv "$old" "$backup/previous-installation"; fi
if ! mv "$stage" "$new"; then
 if [[ -e "$backup/previous-installation" ]]; then mv "$backup/previous-installation" "$old"; fi
 die "Instalace selhala, původní verze obnovena."
fi
stage=''
cat > "$backup/launcher" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Superko Audio Cleaner
Exec="$new/start"
Icon=$new/icon.svg
Terminal=false
Categories=AudioVideo;Audio;
StartupWMClass=superko-audio-cleaner-v5
DESKTOP
install -m 644 "$backup/launcher" "$desktop"
cat > "$backup/command" <<'CMD'
#!/bin/bash
exec "$HOME/.local/share/superko-audio-cleaner-v5/start" "$@"
CMD
install -m700 "$backup/command" "$cli"
echo "Installed 5.5.0. Start from Applications."
