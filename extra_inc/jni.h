/* Minimal jni.h stub: libbluray's BD-J native bridge compiles against this;
 * at runtime no JVM is present, so BD-J stays disabled (graceful). Mirrors
 * the real JNI shape: JNIEnv/JavaVM are pointers to interface tables. */
#ifndef _JNI_H_STUB_
#define _JNI_H_STUB_
#include <stdint.h>
#define JNIEXPORT
#define JNICALL
#define JNI_OK 0
#define JNI_FALSE 0
#define JNI_TRUE 1
#define JNI_VERSION_1_4 0x00010004
#define JNI_VERSION_1_6 0x00010006
typedef int32_t jint;
typedef int64_t jlong;
typedef uint8_t jboolean;
typedef uint8_t jbyte;
typedef int16_t jshort;
typedef int16_t jsize;
typedef void* jclass;
typedef void* jmethodID;
typedef void* jfieldID;
typedef void* jstring;
typedef void* jbyteArray;
typedef void* jobjectArray;
typedef void* jobject;
typedef struct JNINativeMethod { const char* name; const char* signature; void* fnPtr; } JNINativeMethod;
typedef struct JavaVMOption_ { char* optionString; void* extraInfo; } JavaVMOption;
typedef struct JavaVMInitArgs_ { jint version; jint nOptions; JavaVMOption* options; jboolean ignoreUnrecognized; } JavaVMInitArgs;

struct JNINativeInterface_;
typedef const struct JNINativeInterface_ *JNIEnv;
struct JNINativeInterface_ {
    void* reserved0;
    void* reserved1;
    void* reserved2;
    void* reserved3;
    jclass      (*FindClass)(void*, const char*);
    jmethodID   (*GetMethodID)(void*, jclass, const char*, const char*);
    jmethodID   (*GetStaticMethodID)(void*, jclass, const char*, const char*);
    jstring     (*NewStringUTF)(void*, const char*);
    jobjectArray (*NewObjectArray)(void*, jsize, jclass, jobject);
    void        (*SetObjectArrayElement)(void*, jobjectArray, jsize, jobject);
    jobject     (*NewObjectV)(void*, jclass, jmethodID, void*);
    jboolean    (*CallStaticBooleanMethod)(void*, jclass, jmethodID, ...);
    void        (*CallStaticVoidMethod)(void*, jclass, jmethodID, ...);
    void        (*DeleteLocalRef)(void*, jobject);
    void        (*ExceptionClear)(void*);
    void        (*ExceptionDescribe)(void*);
    jobject     (*ExceptionOccurred)(void*);
    jint        (*RegisterNatives)(void*, jclass, const JNINativeMethod*, jint);
    jint        (*UnregisterNatives)(void*, jclass);
    jint        (*GetVersion)(void*);
};

struct JNIInvokeInterface_;
typedef const struct JNIInvokeInterface_ *JavaVM;
struct JNIInvokeInterface_ {
    void* reserved0;
    void* reserved1;
    void* reserved2;
    jint (*DestroyJavaVM)(void*);
    jint (*AttachCurrentThread)(void*, void**, void*);
    jint (*DetachCurrentThread)(void*);
    jint (*GetEnv)(void*, void**, jint);
    jint (*AttachCurrentThreadAsDaemon)(void*, void**, void*);
};
#endif