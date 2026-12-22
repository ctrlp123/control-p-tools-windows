// The first page of a PDF as its picture in Windows folders. Windows' own PDF reader draws it; Windows runs this in a separate process.
#include <windows.h>
#include <shlwapi.h>
#include <shcore.h>
#include <thumbcache.h>
#include <wincodec.h>
#include <new>
#include <algorithm>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Storage.Streams.h>
#include <winrt/Windows.Data.Pdf.h>
using namespace winrt; using namespace winrt::Windows::Storage::Streams; using namespace winrt::Windows::Data::Pdf;
static const CLSID ID = { 0x6E0F3B52, 0x9C1D, 0x4B7A, { 0xA0, 0xC4, 0x5D, 0x2F, 0x7E, 0x18, 0xC3, 0xA9 } };
static long live = 0;
static HRESULT draw(IStream* in, UINT cx, HBITMAP* out) try {
  IRandomAccessStream s{ nullptr }; check_hresult(CreateRandomAccessStreamOverStream(in, BSOS_DEFAULT, guid_of<IRandomAccessStream>(), put_abi(s)));
  auto doc = PdfDocument::LoadFromStreamAsync(s).get(); if (!doc.PageCount()) return E_FAIL; auto page = doc.GetPage(0); auto z = page.Size(); double k = cx / (double)(std::max)(z.Width, z.Height);
  PdfPageRenderOptions o; o.DestinationWidth((std::max)(1u, (uint32_t)(z.Width * k + .5))); o.DestinationHeight((std::max)(1u, (uint32_t)(z.Height * k + .5)));
  InMemoryRandomAccessStream m; page.RenderToStreamAsync(m, o).get(); m.Seek(0); com_ptr<IStream> r; check_hresult(CreateStreamOverRandomAccessStream(winrt::get_unknown(m), IID_PPV_ARGS(r.put())));
  auto f = create_instance<IWICImagingFactory>(CLSID_WICImagingFactory); com_ptr<IWICBitmapDecoder> d; check_hresult(f->CreateDecoderFromStream(r.get(), nullptr, WICDecodeMetadataCacheOnDemand, d.put())); com_ptr<IWICBitmapFrameDecode> fr; check_hresult(d->GetFrame(0, fr.put()));
  com_ptr<IWICFormatConverter> c; check_hresult(f->CreateFormatConverter(c.put())); check_hresult(c->Initialize(fr.get(), GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom)); UINT w, h; check_hresult(c->GetSize(&w, &h));
  BITMAPINFO b{}; b.bmiHeader = { sizeof(BITMAPINFOHEADER), (LONG)w, -(LONG)h, 1, 32, BI_RGB }; void* bits = nullptr; HBITMAP bm = CreateDIBSection(nullptr, &b, DIB_RGB_COLORS, &bits, nullptr, 0); if (!bm) return E_OUTOFMEMORY;
  HRESULT hr = c->CopyPixels(nullptr, w * 4, w * 4 * h, (BYTE*)bits); if (FAILED(hr)) { DeleteObject(bm); return hr; }
  auto* p = (DWORD*)bits; for (UINT i = 0; i < w * h; i++) p[i] |= 0xFF000000; for (UINT x = 0; x < w; x++) p[x] = p[(h - 1) * w + x] = 0xFFC8C8C8; for (UINT y = 0; y < h; y++) p[y * w] = p[y * w + w - 1] = 0xFFC8C8C8;   // a thin edge, so a white page shows on white
  *out = bm; return S_OK;
} catch (...) { return to_hresult(); }
struct Thumb : IThumbnailProvider, IInitializeWithStream {
  long n = 1; com_ptr<IStream> s; Thumb() { InterlockedIncrement(&live); } ~Thumb() { InterlockedDecrement(&live); }
  IFACEMETHODIMP QueryInterface(REFIID i, void** p) override { static const QITAB q[] = { QITABENT(Thumb, IThumbnailProvider), QITABENT(Thumb, IInitializeWithStream), { 0 } }; return QISearch(this, q, i, p); }
  IFACEMETHODIMP_(ULONG) AddRef() override { return InterlockedIncrement(&n); } IFACEMETHODIMP_(ULONG) Release() override { long r = InterlockedDecrement(&n); if (!r) delete this; return r; }
  IFACEMETHODIMP Initialize(IStream* x, DWORD) override { if (s) return HRESULT_FROM_WIN32(ERROR_ALREADY_INITIALIZED); s.copy_from(x); return S_OK; }
  // Windows' PDF reader has to be waited for, which isn't allowed on a window thread, so it gets a thread of its own with a copy of the file
  IFACEMETHODIMP GetThumbnail(UINT cx, HBITMAP* bm, WTS_ALPHATYPE* a) override {
    if (!s || !bm || !a) return E_POINTER; *bm = nullptr; *a = WTSAT_RGB; com_ptr<IStream> m; HRESULT hr = CreateStreamOnHGlobal(nullptr, TRUE, m.put()); if (FAILED(hr)) return hr; ULARGE_INTEGER all; all.QuadPart = MAXULONGLONG; STATSTG st{}; if (SUCCEEDED(s->Stat(&st, STATFLAG_NONAME))) { if (st.cbSize.QuadPart > 300ull * 1024 * 1024) return E_FAIL; all = st.cbSize; }
    hr = s->CopyTo(m.get(), all, nullptr, nullptr); if (FAILED(hr)) return hr; m->Seek({ 0 }, STREAM_SEEK_SET, nullptr); struct J { IStream* s; UINT cx; HBITMAP bm; HRESULT hr; } j{ m.get(), cx, nullptr, E_FAIL };
    HANDLE t = CreateThread(nullptr, 0, [](void* v) -> DWORD { auto& j = *(J*)v; HRESULT c = CoInitializeEx(nullptr, COINIT_MULTITHREADED); j.hr = draw(j.s, j.cx, &j.bm); if (SUCCEEDED(c)) CoUninitialize(); return 0; }, &j, 0, nullptr); if (!t) return E_FAIL; WaitForSingleObject(t, INFINITE); CloseHandle(t); *bm = j.bm; return j.hr;
  }
};
struct Factory : IClassFactory {
  IFACEMETHODIMP QueryInterface(REFIID i, void** p) override { static const QITAB q[] = { QITABENT(Factory, IClassFactory), { 0 } }; return QISearch(this, q, i, p); }
  IFACEMETHODIMP_(ULONG) AddRef() override { return 2; } IFACEMETHODIMP_(ULONG) Release() override { return 1; }
  IFACEMETHODIMP CreateInstance(IUnknown* o, REFIID i, void** p) override { *p = nullptr; if (o) return CLASS_E_NOAGGREGATION; auto* t = new (std::nothrow) Thumb; if (!t) return E_OUTOFMEMORY; HRESULT h = t->QueryInterface(i, p); t->Release(); return h; }
  IFACEMETHODIMP LockServer(BOOL l) override { l ? InterlockedIncrement(&live) : InterlockedDecrement(&live); return S_OK; }
};
static Factory factory;
STDAPI DllGetClassObject(REFCLSID c, REFIID i, void** p) { *p = nullptr; return c == ID ? factory.QueryInterface(i, p) : CLASS_E_CLASSNOTAVAILABLE; }
STDAPI DllCanUnloadNow() { return live ? S_FALSE : S_OK; }
