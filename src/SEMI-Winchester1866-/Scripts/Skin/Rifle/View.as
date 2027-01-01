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
	class ViewRifleSkin: 
	IToolSkin, IViewToolSkin, IWeaponSkin,
	BasicViewWeapon {
		private AudioDevice@ audioDevice;
		private Model@ gunModel0;
		private Model@ gunModel21;
		private Model@ gunModel43;
		private Model@ gunModel65;
		private Model@ Hammer;


		private AudioChunk@ fireSound;
		private AudioChunk@ fireFarSound;
		private AudioChunk@ fireStereoSound;
		private AudioChunk@ reloadSound;
		private AudioChunk@ reload;
		private ConfigItem Png("rifle_png", "0");
		private ConfigItem volume("rifle_volume", "0.5");


		// scale of the weapon
		private float globalScale = 0.01;

		
		// Creates a rotation matrix from euler angles (in the form of a Vector3) x-y-z
		Matrix4 CreateEulerAnglesMatrix( Vector3 angles ) {
			Matrix4 mat = CreateRotateMatrix( Vector3(1.0, 0.0, 0.0), angles.x );
			mat = CreateRotateMatrix( Vector3(0.0, 1.0, 0.0), angles.y ) * mat;
			mat = CreateRotateMatrix( Vector3(0.0, 0.0, 1.0), angles.z ) * mat;
			
			return mat;
		}
	
		// select easing functions
		float quadraticIn(float per) {
			return (per*per);
		}
		
		float quadraticOut(float per) {
			return -(per * (per-2));
		}
		
		float cubicIn(float per) {
			return (per*per*per);
		}
		
		float cubicOut(float per) {
			per = per-1;
			return (per*per*per + 1);
		}
			
		ViewRifleSkin(Renderer@ r, AudioDevice@ dev){
			super(r);
			@audioDevice = dev;
			@gunModel0 = renderer.RegisterModel
				("Models/Weapons/Rifle/0.kv6");	
			@gunModel21 = renderer.RegisterModel
				("Models/Weapons/Rifle/21.kv6");	
			@gunModel43 = renderer.RegisterModel
				("Models/Weapons/Rifle/43.kv6");	
			@gunModel65 = renderer.RegisterModel
				("Models/Weapons/Rifle/65.kv6");
			@Hammer = renderer.RegisterModel
				("Models/Weapons/Rifle/Hammer.kv6");
			
			@fireSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/FireLocal.opus");
			@fireFarSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/FireFar.opus");
			@fireStereoSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/FireStereo.opus");
			@reloadSound = dev.RegisterSound
				("Sounds/Weapons/Rifle/ReloadLocal.opus");
			@reload = dev.RegisterSound
				("Sounds/Weapons/Rifle/Reload.opus");
		}
		
		void Update(float dt) {
			BasicViewWeapon::Update(dt);
		}
		
		void WeaponFired(){
			BasicViewWeapon::WeaponFired();
			
			if(!IsMuted){
				Vector3 origin = Vector3(0.f, -2.f, 0.f);
				AudioParam param;
				param.volume = 8.0;
				audioDevice.PlayLocal(fireSound, origin, param);
				
				param.referenceDistance = 4.0;
				param.volume = volume.FloatValue;
				audioDevice.PlayLocal(fireFarSound, origin, param);
				param.referenceDistance = 1.0;
				audioDevice.PlayLocal(fireStereoSound, origin, param);
				
				AudioParam prm;
				prm.volume = 1.0;
				audioDevice.PlayLocal(reload, origin, prm);
					
			}
		}
		
		void ReloadingWeapon() {
			if(!IsMuted){
				Vector3 origin = Vector3(0.4, -0.3, 0.5);
				AudioParam param;
				param.volume = 1.0;
				audioDevice.PlayLocal(reloadSound, origin, param);
			}
		}
		
		// draw the 2D crosshairs
		void Draw2D() {
			if(AimDownSightState > 0.6){
			
			if (Png.IntValue == 1){
				Image@ img = renderer.RegisterImage("Gfx/rifle_scope1.png");
				float height = renderer.ScreenHeight;
				float width = height * (800.f / 600.f); 
				renderer.Color = (Vector4(1.f, 1.f, 1.f, 1.f));
				renderer.DrawImage(img,
					AABB2((renderer.ScreenWidth - width) * 0.5f,
							(renderer.ScreenHeight - height) * 0.5f,
							width, height));
				return;
				}
				
			else if (Png.IntValue == 2){
				Image@ img = renderer.RegisterImage("Gfx/rifle_scope2.png");
				float height = renderer.ScreenHeight;
				float width = height * (800.f / 600.f); 
				renderer.Color = (Vector4(1.f, 1.f, 1.f, 1.f));
				renderer.DrawImage(img,
					AABB2((renderer.ScreenWidth - width) * 0.5f,
							(renderer.ScreenHeight - height) * 0.5f,
							width, height));
				return;
				}
				
			else if (Png.IntValue == 3){
				Image@ img = renderer.RegisterImage("Gfx/rifle_scope3.png");
				float height = renderer.ScreenHeight;
				float width = height * (800.f / 600.f); 
				renderer.Color = (Vector4(1.f, 1.f, 1.f, 1.f));
				renderer.DrawImage(img,
					AABB2((renderer.ScreenWidth - width) * 0.5f,
							(renderer.ScreenHeight - height) * 0.5f,
							width, height));
				return;
				}
			}
			if(AimDownSightState == 0){
			
			BasicViewWeapon::Draw2D();
			}
			
		}
		
		// redefined from BasicViewWeapon.as
		Matrix4 GetViewWeaponMatrix() {	
			Matrix4 mat;
			// sprinting animation					
			if(sprintState > 0.0) {
				sprintState = quadraticIn(sprintState);
				mat = CreateEulerAnglesMatrix(Vector3(0.2, -0.0, -0.2)*sprintState) * mat;
				mat = CreateTranslateMatrix(Vector3(0.1, -0.2, 0.05)*sprintState) * mat;
			}
			
			// raise gun animation
			if(raiseState < 1.0) {
				float putdown = 1.0 - raiseState;
				putdown = cubicIn(putdown);
				mat = CreateRotateMatrix(Vector3(0.0, 0.0, 1.0),
					putdown * -1.3) * mat;
				mat = CreateRotateMatrix(Vector3(0.0, 1.0, 0.0),
					putdown * 0.2) * mat;
				mat = CreateTranslateMatrix(Vector3(0.1, -0.3, 0.8)
					* putdown) * mat;
			}
			
			// recoil animation
			Vector3 recoilRot;
			Vector3 recoilOffset;
			if(readyState < 0.1) {
				float per = (readyState/0.1);
				per = cubicOut(per);
				recoilRot = Vector3(-0.1, 0.0, 0.0) * per;
				recoilOffset = Vector3(0.0, -0.08, -0.02) * per;
			} else if(readyState < 0.2) {
				recoilRot = Vector3(-0.1, 0.0, 0.0);
				recoilOffset = Vector3(0.0, -0.08, -0.02);
			} else if(readyState < 0.4) {
				float per = ( (readyState-0.2)/(0.4-0.2) );
				per = SmoothStep(per);
				recoilRot = Mix(Vector3(-0.1, 0.0, 0.0), Vector3(0.05, 0.0, 0.0), per);
				recoilOffset = Mix(Vector3(0.0, -0.08, -0.02), Vector3(0.0, 0.0, 0.0), per);
			} else if(readyState < 0.8) {
				float per = ( (readyState-0.4)/(0.8-0.4) );
				per = SmoothStep(per);
				recoilRot = Mix(Vector3(0.05, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), per);
				recoilOffset = Vector3(0.0, 0.0, 0.0);
			}
			// No recoil when the player is aiming. Multiply by (1 - aimScopingState)
			float unSightState = 1.0-AimDownSightStateSmooth;
			mat = CreateEulerAnglesMatrix(recoilRot*unSightState) * mat;
			mat = mat * CreateTranslateMatrix(recoilOffset*unSightState);
			
			// default offset from when the player is not aiming (i.e. default position)
			mat = CreateTranslateMatrix( Mix( Vector3(-0.13, 0.3,0.2), Vector3(0.0, 0.05, 4.5 *globalScale), AimDownSightStateSmooth)) * mat; 

			// offset from when the player is walking
			// again, don't move the gun when the weapon is aimed
			mat = CreateTranslateMatrix(swing * GetMotionGain() * unSightState) * mat;

			// twist the gun when strafing
			// don't rotate when scoped
			mat = mat * CreateEulerAnglesMatrix(Vector3(0.0, 2.0*swing.x, 0.0)*unSightState);
			
			// mirror geometry when left-handed
			if (cg_viewWeaponSide.FloatValue < 0.0F)
				mat = CreateScaleMatrix(Vector3(-1.0F, 1.0F, 1.0F)) * mat;

			return mat;
		}
		
		void AddToScene() {
			Matrix4 mat = CreateScaleMatrix(globalScale);
			mat = GetViewWeaponMatrix() * mat;
			
			Vector3 leftHand, rightHand, rightHand0, rightHand2, rightHand3, rightHand5;
			
			leftHand = mat * Vector3(2.f, 40.f, 2.f);
			rightHand = mat * Vector3(0.f, -2.0f, 0.f);
			
			rightHand0 = Vector3(0.f, -2.0f, 0.f);
			rightHand2 = Vector3(6.f, 10.f, -22.f);
			rightHand3 = Vector3(6.f, 0.f, -20.f);
			rightHand5 = Vector3(0.f, 0.f, 15.f);
			
			Matrix4 weapMatrix;
			ModelRenderParam param;
			param.depthHack = true;
			weapMatrix = eyeMatrix * mat;
			if(AimDownSightStateSmooth < 0.6) {	
				if(IsReloading) {
				    if(reloadProgress < 0.16) {
						weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * reloadProgress / 0.16);
						leftHand = mat * Mix(Vector3(0.f, 40.f, 0.f), Vector3(25, 30, -19), reloadProgress / 0.16);
						
					} else if(reloadProgress < 0.24) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat *  Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.16)/(0.24-0.16) );
					per = SmoothStep(per);
					rightHand = mat * (Mix(Vector3(0.f, -2.0f, 0.f) , rightHand3, per));

					} else if(reloadProgress < 0.32) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.24)/(0.32-0.24) );
					per = quadraticOut(per);
					rightHand = mat * (Mix(rightHand3, rightHand2, per));

					} else if(reloadProgress < 0.38) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat *  Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.32)/(0.38-0.32) );
					per = quadraticOut(per);
					rightHand = mat * rightHand2;

					} else if(reloadProgress < 0.44) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.38)/(0.44-0.38) );
					per = quadraticIn(per);
					rightHand = mat * (Mix(rightHand2, rightHand3, per));
					
					} else if(reloadProgress < 0.5) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.44)/(0.5-0.44) );
					per = quadraticOut(per);
					rightHand = mat * (Mix(rightHand3, rightHand2, per));
	
					} else if(reloadProgress < 0.54) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.50)/(0.54-0.50) );
					per = quadraticIn(per);
					rightHand = mat * rightHand2;
					
					} else if(reloadProgress < 0.60) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.54)/(0.60-0.54) );
					per = quadraticOut(per);
					rightHand = mat * (Mix(rightHand2, rightHand3, per));
					
					} else if(reloadProgress < 0.70) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.60)/(0.70-0.60) );
					per = SmoothStep(per);
					rightHand = mat * (Mix(rightHand3, rightHand2, per));

					} else if(reloadProgress < 0.78) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					rightHand = mat * rightHand2;

					} else if(reloadProgress < 0.86) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.78)/(0.86-0.78) );
					per = quadraticOut(per);
					rightHand = mat * (Mix(rightHand2, rightHand3, per));

					} else if(reloadProgress < 0.9) {
					weapMatrix *= CreateEulerAnglesMatrix( Vector3(-1.f, -0.9f, 0.4f) * 1);
					leftHand = mat * Vector3(25, 30, -19);
					float per = ( (reloadProgress-0.86)/(0.9-0.86) );
					per = quadraticOut(per);
					rightHand = mat * (Mix(rightHand3, Vector3(0.f, -2.0f, 0.f), per));

					} else if(reloadProgress < 1.0) {
					float per = ( (reloadProgress-0.9)/(1.0-0.9) );
					per = quadraticOut(per);
					weapMatrix *= CreateEulerAnglesMatrix( Mix( Vector3(-1.f, -0.9f, 0.4f), Vector3(0.f, 0.f, 0.f), per) );
					leftHand = mat * Mix(Vector3(25, 30, -19), Vector3(2.f, 40.f, 2.f), per);
					}
				}
				}else{	
				   if (Png.IntValue > 0){
				   leftHand = mat * Vector3(5.f, -777.f, 10.f);
				   rightHand = mat * Vector3(0.f, -777.0f, 0.f);
				   weapMatrix *= CreateTranslateMatrix(0.f, -777.f, 6.2f);
				   }else{
				   leftHand = mat * Vector3(5.f, 80.f, 10.f);
				   weapMatrix *= CreateTranslateMatrix(0.f, 20.f, 6.2f);
				   }
				
				}

				weapMatrix *= CreateTranslateMatrix(0.f, 40.f, -4.f);
			    weapMatrix *= CreateScaleMatrix(0.23f);
				param.matrix = weapMatrix;
				renderer.AddModel(gunModel43, param);
				renderer.AddModel(gunModel21, param);
				
				weapMatrix *= CreateTranslateMatrix(1.f, -150.9f, 0.f);
				param.matrix = weapMatrix;
				renderer.AddModel(gunModel0, param);
				renderer.AddModel(gunModel65, param);
				
				weapMatrix *= CreateTranslateMatrix(-1, -13, -1.9f);
				
				if (ReadyState < 1.f){
				   if (ReadyState < 0.3f){
					float per = ( (ReadyState -0.0)/(0.3-0.0) );
					weapMatrix *= CreateEulerAnglesMatrix(Vector3(0.f, 0.f, 0.f) * 0.f);
					rightHand = mat * Mix(rightHand, rightHand5, SmoothStep(per));
					
				   }else if (ReadyState < 0.6f){
					float per = ( (ReadyState -0.3)/(0.6-0.3) );
					rightHand = mat * Mix(rightHand5, rightHand0, SmoothStep(per));
					weapMatrix *= CreateEulerAnglesMatrix(Mix(Vector3 (0.0f, 0.0f, 0.0f), Vector3 (-0.8f, 0.0f, 0.0f), per));
					


				  }else if (ReadyState <1.0f){
					float per = ( (ReadyState -0.8)/(1.0-0.8) );
					weapMatrix *= CreateEulerAnglesMatrix(Mix(Vector3 (-0.8f, 0.0f, 0.0f), Vector3 (-0.8f, 0.0f, 0.0f), per));
					rightHand = mat * rightHand0;

				  }
			    }else{
				
				weapMatrix *= CreateEulerAnglesMatrix(Vector3(-0.8f, 0.f, 0.f) * 1);
				
				}
				
				param.matrix = weapMatrix;
				renderer.AddModel(Hammer, param);
				

				LeftHandPosition = leftHand;
				RightHandPosition = rightHand;
			
		}
	}
	
	IWeaponSkin@ CreateViewRifleSkin(Renderer@ r, AudioDevice@ dev) {
		return ViewRifleSkin(r, dev);
	}
}
