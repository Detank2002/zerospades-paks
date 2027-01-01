/*
 Copyright (c) 2013 yvt
 Modified by Paratrooper
 Modified by Nuceto
 
 This file is part of OpenSpades.

 OpenSpades is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 OpenSpades is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with OpenSpades.  If not, see <http://www.gnu.org/licenses/>.

 */

 namespace spades {
	class ThirdPersonRifleSkin:
	IToolSkin, IThirdPersonToolSkin, IWeaponSkin, IWeaponSkin2 {
		private float sprintState;
		private float raiseState;
		private Vector3 teamColor;
		private bool muted = true;
		private Matrix4 originMatrix;
		private float aimDownSightState;
		private float readyState;
		private bool reloading;
		private float reloadProgress;
		private int ammo, clipSize;

		private float environmentRoom;
		private float environmentSize;
		private float environmentDistance;
		private Vector3 soundOrigin;
		private ConfigItem usp_spr("usp_spr", "1");

		float SprintState {
			set { sprintState = value; }
		}

		float RaiseState {
			set { raiseState = value; }
		}

		bool IsMuted {
			set { muted = value; }
		}

		Vector3 TeamColor {
			set { teamColor = value; }
		}

		Matrix4 OriginMatrix {
			set { originMatrix = value; }
		}

		float PitchBias {
			get { return 0.f; }
		}

		float AimDownSightState {
			set { aimDownSightState = value; }
		}

		bool IsReloading {
			set { reloading = value; }
		}
		float ReloadProgress {
			set { reloadProgress = value; }
		}
		int Ammo {
			set { ammo = value; }
		}
		int ClipSize {
			set { clipSize = value; }
		}

		float ReadyState {
			set { readyState = value; }
		}

		// IWeaponSkin2
		void SetSoundEnvironment(float room, float size, float distance) {
			environmentRoom = room;
			environmentSize = size;
			environmentDistance = distance;
		}
		Vector3 SoundOrigin {
			set { soundOrigin = value; }
		}

		private Renderer@ renderer;
		private AudioDevice@ audioDevice;
		private Model@ Bottom;
		private Model@ Mid;
		private Model@ Top;
		private Model@ Supressor;
		private Model@ MagazineFull;
        private Model@ chargingHandleModel;
		private AudioChunk@ fireFarSound;
		private AudioChunk@ fireStereoSound;
		private AudioChunk@ reloadSound;
		private AudioChunk@ fireNoSpr;
		private AudioChunk@ fireNoSprFar;

		ThirdPersonRifleSkin(Renderer@ r, AudioDevice@ dev) {
			@renderer = r;
			@audioDevice = dev;
			@Bottom = renderer.RegisterModel
                ("Models/Weapons/Rifle/Bottom.kv6");
			@Mid = renderer.RegisterModel
                ("Models/Weapons/Rifle/Mid.kv6");
			@Top = renderer.RegisterModel
                ("Models/Weapons/Rifle/Top.kv6");
			@Supressor = renderer.RegisterModel
                ("Models/Weapons/Rifle/Supressor.kv6");
            @MagazineFull = renderer.RegisterModel
                ("Models/Weapons/Rifle/MagazineFull.kv6");
            @chargingHandleModel = renderer.RegisterModel
                ("Models/Weapons/Rifle/ChargingHandle.kv6");

			@fireFarSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/FireFar.opus");
			@fireStereoSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/FireStereo.opus");
			@reloadSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/Reload.opus");
			@fireNoSpr = dev.RegisterSound
                ("Sounds/Weapons/Rifle/FireNoSpr.opus");
			@fireNoSprFar = dev.RegisterSound
                ("Sounds/Weapons/Rifle/FireNoSprFar.opus");
		}

		void Update(float dt) {
		}

		void WeaponFired(){
			if(!muted){
				Vector3 origin = soundOrigin;
				AudioParam param;
				param.volume = 1.f;
				param.referenceDistance = 26.f;
				if(usp_spr.IntValue > 0){
				   audioDevice.Play(fireFarSound, origin, param);
				}else{
				   audioDevice.Play(fireNoSprFar, origin, param);
				}
				param.referenceDistance = 2.f;
				param.volume = 1.f;
				if(usp_spr.IntValue > 0){
				   audioDevice.Play(fireStereoSound, origin, param);
				}else{
				   param.volume = 0.5f;
				   audioDevice.Play(fireNoSpr, origin, param);
				}
			}
		}

		void ReloadingWeapon() {
			if(!muted){
				Vector3 origin = soundOrigin;
				AudioParam param;
				param.volume = 0.2f;
				audioDevice.Play(reloadSound, origin, param);
			}
		}

		void ReloadedWeapon() {
		}

		void AddToScene() {
			Matrix4 mat = CreateScaleMatrix(0.0015f);
			mat *= CreateRotateMatrix(Vector3(0, 0, -1), 3.12f);
			
			ModelRenderParam param;
            Matrix4 weapMatrix = originMatrix * mat;
            weapMatrix *= CreateTranslateMatrix(-260.f, 550.f, 40.f);
			param.matrix = weapMatrix;
            renderer.AddModel(Bottom, param);
			renderer.AddModel(Mid, param);
			renderer.AddModel(Top, param);
			renderer.AddModel(chargingHandleModel, param);
			if(usp_spr.IntValue > 0){
			   renderer.AddModel(Supressor, param);
			}
		}
	}

	IWeaponSkin@ CreateThirdPersonRifleSkin(Renderer@ r, AudioDevice@ dev) {
		return ThirdPersonRifleSkin(r, dev);
	}
}
